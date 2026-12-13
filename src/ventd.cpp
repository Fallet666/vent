#include "smc_backend.h"
#include "daemon_ipc.h"
#include "vent_config.h"
#include <iostream>
#include <cstring>
#include <cmath>
#include <cstdio>
#include <csignal>
#include <chrono>
#include <thread>
#include <atomic>
#include <algorithm>
#include <unordered_map>
#include <unordered_set>
#include <utility>
#include <vector>
#include <string>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <poll.h>
#include <IOKit/IOMessage.h>
#include <IOKit/pwr_mgt/IOPMLib.h>

using namespace vent;

static std::atomic<bool> g_running{true};

static void handle_signal(int) {
    g_running = false;
}

static bool parse_fan_index(const std::string& value, uint32_t& index) {
    try {
        size_t used = 0;
        const auto parsed = std::stoul(value, &used);
        if (used != value.size() || parsed >= MAX_FANS) {
            return false;
        }
        index = static_cast<uint32_t>(parsed);
        return true;
    } catch (const std::exception&) {
        return false;
    }
}

static bool safe_stof(const std::string& value, float& result) {
    try {
        size_t used = 0;
        result = std::stof(value, &used);
        return used == value.size() && std::isfinite(result);
    } catch (const std::exception&) {
        return false;
    }
}

static bool set_nonblocking(int fd) {
    int flags = fcntl(fd, F_GETFL, 0);
    return fcntl(fd, F_SETFL, flags | O_NONBLOCK) == 0;
}

struct ClientState {
    int fd;
    std::string buffer;
};

enum class ControlMode {
    Auto,
    ManualRPM,
    AutoTemp,
};

struct PowerState {
    SMCBackend& backend;
    std::unordered_map<uint32_t, float>& overrides;
    bool& overrides_dirty;
    ControlMode& mode;
    io_connect_t connection = IO_OBJECT_NULL;
    bool sleeping = false;
    std::unordered_set<uint32_t> failed_releases{};

    void retry_releases() {
        if (sleeping) {
            return;
        }
        for (auto it = failed_releases.begin(); it != failed_releases.end();) {
            // A new target supersedes a pending release from the previous session.
            if (overrides.count(*it) || backend.set_fan_manual_mode(*it, false)) {
                it = failed_releases.erase(it);
            } else {
                ++it;
            }
        }
    }
};

static void power_callback(void* context, io_service_t, natural_t message, void* argument) {
    auto& state = *static_cast<PowerState*>(context);
    if (message == kIOMessageCanSystemSleep) {
        IOAllowPowerChange(state.connection, reinterpret_cast<intptr_t>(argument));
    } else if (message == kIOMessageSystemWillSleep) {
        state.sleeping = true;
        auto fans = state.backend.get_all_fans();
        auto fan_indices = std::move(state.failed_releases);
        for (const auto& fan : fans) {
            fan_indices.insert(fan.index);
        }
        for (const auto& [index, speed] : state.overrides) {
            (void)speed;
            fan_indices.insert(index);
        }
        state.failed_releases.clear();
        for (uint32_t index : fan_indices) {
            if (!state.backend.set_fan_manual_mode(index, false)) {
                state.failed_releases.insert(index);
                std::cerr << "sleep: failed to set fan " << index << " to auto\n";
            }
        }
        state.overrides.clear();
        state.overrides_dirty = false;
        state.mode = ControlMode::Auto;
        IOAllowPowerChange(state.connection, reinterpret_cast<intptr_t>(argument));
    } else if (message == kIOMessageSystemHasPoweredOn) {
        state.backend.invalidate_temperature_cache();
        state.sleeping = false;
        state.retry_releases();
    }
}

static const char* control_mode_to_string(ControlMode mode) {
    switch (mode) {
        case ControlMode::Auto: return "AUTO";
        case ControlMode::ManualRPM: return "MANUAL_RPM";
        case ControlMode::AutoTemp: return "AUTO_TEMP";
    }
    return "AUTO";
}

static float hottest_temperature(const std::vector<TemperatureInfo>& temperatures) {
    float maximum = 0.0f;
    for (const auto& temperature : temperatures) {
        if (is_temperature_usable(temperature.key, temperature.value)) {
            maximum = std::max(maximum, temperature.value);
        }
    }
    return maximum;
}

static float common_min_speed(const std::vector<FanInfo>& fans) {
    float speed = 0.0f;
    for (const auto& fan : fans) {
        speed = std::max(speed, fan.min_speed);
    }
    return speed;
}

static float common_max_speed(const std::vector<FanInfo>& fans) {
    if (fans.empty()) {
        return 0.0f;
    }
    float speed = fans.front().max_speed;
    for (const auto& fan : fans) {
        speed = std::min(speed, fan.max_speed);
    }
    return speed;
}

static float rpm_for_temperature(float current_temperature, float target_temperature, float min_speed, float max_speed) {
    if (max_speed <= min_speed) {
        return min_speed;
    }
    float normalized = (current_temperature - target_temperature + AUTO_TEMPERATURE_RESPONSE_OFFSET_C) /
        AUTO_TEMPERATURE_FULL_SPEED_SPAN_C;
    normalized = std::clamp(normalized, 0.0f, 1.0f);
    return min_speed + (max_speed - min_speed) * normalized;
}

// get_fan(index) can return a record even when the SMC has no such fan.
static std::optional<FanInfo> detected_fan(SMCBackend& backend, uint32_t index) {
    for (const auto& fan : backend.get_all_fans()) {
        if (fan.index == index) {
            return fan;
        }
    }
    return std::nullopt;
}

static bool valid_fan_speed(const FanInfo& fan, float speed) {
    return fan.min_speed >= 0 && fan.max_speed > fan.min_speed &&
        speed >= fan.min_speed && speed <= fan.max_speed && std::isfinite(speed);
}

static uid_t console_user() {
    struct stat console{};
    return stat("/dev/console", &console) == 0 ? console.st_uid : 0;
}

static bool set_socket_owner(uid_t uid) {
    return chown(DAEMON_SOCKET_PATH, uid, 0) == 0 && chmod(DAEMON_SOCKET_PATH, 0600) == 0;
}

int main(int argc, char** argv) {
    for (int i = 1; i < argc; ++i) {
        if (strcmp(argv[i], "--help") == 0 || strcmp(argv[i], "-h") == 0) {
            std::cerr << "ventd - macOS Vent Daemon\n";
            std::cerr << "Usage: ventd [options]\n";
            std::cerr << "  -f, --foreground    Accepted for compatibility; daemon always stays in foreground\n";
            std::cerr << "  -h, --help          Show this help\n";
            return 0;
        }
    }

    struct stat directory{};
    if (geteuid() != 0 ||
        (mkdir(DAEMON_RUNTIME_DIR, 0755) != 0 && errno != EEXIST) ||
        lstat(DAEMON_RUNTIME_DIR, &directory) != 0 || !S_ISDIR(directory.st_mode) ||
        directory.st_uid != 0 || (directory.st_mode & 0022) != 0) {
        std::cerr << "A protected root-owned runtime directory is required.\n";
        return 1;
    }

    if (chmod(DAEMON_RUNTIME_DIR, 0755) != 0) {
        return 1;
    }

    // Open SMC
    auto backend = create_smc_backend();
    if (!backend) {
        std::cerr << "Failed to open SMC\n";
        return 1;
    }
    std::cerr << "SMC opened: " << backend->get_platform_name() << "\n";

    // Single-instance guard via PID file
    int pid_fd = open(DAEMON_PID_PATH, O_CREAT | O_WRONLY | O_NOFOLLOW, 0644);
    if (pid_fd < 0) {
        std::cerr << "Could not open daemon lock.\n";
        return 1;
    }
    {
        struct flock fl = {};
        fl.l_type = F_WRLCK;
        fl.l_whence = SEEK_SET;
        if (fcntl(pid_fd, F_SETLK, &fl) < 0) {
            std::cerr << "Another daemon instance is running.\n";
            close(pid_fd);
            return 0;
        }
        // Truncate and write PID
        ftruncate(pid_fd, 0);
        dprintf(pid_fd, "%d\n", getpid());
    }

    // Remove old socket file
    unlink(DAEMON_SOCKET_PATH);

    // Create Unix domain socket
    int server_fd = socket(AF_UNIX, SOCK_STREAM, 0);
    if (server_fd < 0) {
        std::cerr << "Failed to create socket\n";
        return 1;
    }

    struct sockaddr_un addr;
    std::memset(&addr, 0, sizeof(addr));
    addr.sun_family = AF_UNIX;
    std::strncpy(addr.sun_path, DAEMON_SOCKET_PATH, sizeof(addr.sun_path) - 1);
    addr.sun_path[sizeof(addr.sun_path) - 1] = '\0';

    umask(0077);
    if (bind(server_fd, (struct sockaddr*)&addr, sizeof(addr)) < 0) {
        std::cerr << "Failed to bind socket\n";
        close(server_fd);
        return 1;
    }
    uid_t owner = console_user();
    if (!set_socket_owner(owner)) {
        std::cerr << "Could not restrict daemon socket.\n";
        close(server_fd);
        unlink(DAEMON_SOCKET_PATH);
        return 1;
    }
    uint64_t last_owner_check = 0;

    if (listen(server_fd, 8) < 0) {
        std::cerr << "Failed to listen on socket\n";
        close(server_fd);
        return 1;
    }

    if (!set_nonblocking(server_fd)) {
        std::cerr << "Failed to set non-blocking\n";
        close(server_fd);
        return 1;
    }

    // Daemon state
    std::unordered_map<uint32_t, float> overrides;
    bool overrides_dirty = false;
    std::vector<ClientState> clients;
    uint64_t last_reconciliation = 0;
    uint64_t last_temperature_control = 0;
    uint64_t last_temperature_cache = 0;
    ControlMode control_mode = ControlMode::Auto;
    float target_temperature = DEFAULT_TARGET_TEMPERATURE_C;
    float last_hottest_temperature = 0.0f;
    float last_auto_temperature_rpm = 0.0f;
    std::vector<TemperatureInfo> cached_temperatures;

    PowerState power{*backend, overrides, overrides_dirty, control_mode};
    IONotificationPortRef power_port = nullptr;
    io_object_t power_notifier = IO_OBJECT_NULL;
    power.connection = IORegisterForSystemPower(&power, &power_port, power_callback, &power_notifier);
    CFRunLoopSourceRef power_source = nullptr;
    if (power.connection != IO_OBJECT_NULL && power_port) {
        power_source = IONotificationPortGetRunLoopSource(power_port);
        if (power_source) {
            CFRunLoopAddSource(CFRunLoopGetCurrent(), power_source, kCFRunLoopDefaultMode);
        }
    }
    if (!power_source) {
        std::cerr << "Warning: system sleep notifications unavailable; fans may not return to auto before sleep\n";
    }

    auto now_ms = []() -> uint64_t {
        return std::chrono::duration_cast<std::chrono::milliseconds>(
            std::chrono::steady_clock::now().time_since_epoch()).count();
    };

    signal(SIGINT, handle_signal);
    signal(SIGTERM, handle_signal);
    signal(SIGPIPE, SIG_IGN);

    last_reconciliation = now_ms();
    last_temperature_control = now_ms();
    last_temperature_cache = 0;

    // Pre-populate temperature cache so first TEMPS is instant
    cached_temperatures = backend->get_all_temperatures();
    last_hottest_temperature = hottest_temperature(cached_temperatures);
    last_temperature_cache = now_ms();

    std::vector<struct pollfd> pfds;
    std::string temperature_response;

    // Main loop
    while (g_running) {
        CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0, true);
        uint64_t now = now_ms();

        // launchd keeps the helper alive across logout and fast user switching.
        if (now - last_owner_check >= 1000) {
            last_owner_check = now;
            power.retry_releases();
            const uid_t current = console_user();
            if (owner != current) {
                if (!set_socket_owner(current)) {
                    break;
                }
                owner = current;
                if (!power.sleeping) {
                    for (const auto& entry : overrides) {
                        if (!backend->set_fan_manual_mode(entry.first, false)) {
                            power.failed_releases.insert(entry.first);
                            std::cerr << "Session change: failed to return fan to Auto\n";
                        }
                    }
                    overrides.clear();
                    overrides_dirty = true;
                    control_mode = ControlMode::Auto;
                }
                for (const auto& client : clients) {
                    close(client.fd);
                }
                clients.clear();
            }
        }

        // --- Socket I/O ---
        pfds.clear();
        pfds.push_back({server_fd, POLLIN, 0});
        for (auto& c : clients) {
            pfds.push_back({c.fd, POLLIN, 0});
        }

        int poll_ret = poll(pfds.data(), pfds.size(), 50);
        if (poll_ret < 0) {
            if (errno == EINTR) continue;
            break;
        }

        // Accept new connections
        if (pfds[0].revents & POLLIN) {
            while (true) {
                int client_fd = accept(server_fd, nullptr, nullptr);
                if (client_fd < 0) break;
                if (daemon_peer_allowed(client_fd, console_user(), false) && set_nonblocking(client_fd)) {
                    clients.push_back({client_fd, ""});
                } else {
                    close(client_fd);
                }
            }
        }

        // Read from clients
        auto it = clients.begin();
        while (it != clients.end()) {
            int idx = 1 + std::distance(clients.begin(), it);
            bool disconnected = false;

            if (idx < (int)pfds.size() && (pfds[idx].revents & POLLIN)) {
                char buf[4096];
                ssize_t n = read(it->fd, buf, sizeof(buf) - 1);
                if (n > 0) {
                    buf[n] = '\0';
                    it->buffer.append(buf, n);

                    if (it->buffer.size() > 65536) {
                        disconnected = true;
                    }

                    // Process all complete lines
                    size_t pos;
                    while ((pos = it->buffer.find('\n')) != std::string::npos) {
                        std::string line = it->buffer.substr(0, pos);
                        it->buffer.erase(0, pos + 1);

                        // Trim trailing \r
                        if (!line.empty() && line.back() == '\r') {
                            line.pop_back();
                        }

                        auto parts = split_command(line);
                        if (parts.empty()) continue;

                        const std::string& cmd = parts[0];
                        std::string response;

                        CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0, true);
                        if (!daemon_peer_allowed(it->fd, console_user(), cmd == "SHUTDOWN")) {
                            disconnected = true;
                            break;
                        }
                        if (power.sleeping && (cmd == "SET" || cmd == "SETP" || cmd == "SETALL" ||
                                               cmd == "MODE" || cmd == "AUTO" ||
                                               cmd == "AUTOALL")) {
                            response = "ERR System is sleeping";
                        } else if ((cmd == "SET" || cmd == "SETP") && parts.size() >= 3) {
                            uint32_t fan_idx;
                            float requested;
                            if (!parse_fan_index(parts[1], fan_idx) || !safe_stof(parts[2], requested)) {
                                response = "ERR Invalid argument";
                            } else if (const auto fan = detected_fan(*backend, fan_idx)) {
                                const float speed = cmd == "SET" ? requested :
                                    fan->min_speed + (fan->max_speed - fan->min_speed) * (requested / 100.0f);
                                if ((cmd == "SETP" && (requested < 0 || requested > 100)) ||
                                    !valid_fan_speed(*fan, speed)) {
                                    response = "ERR Invalid speed";
                                } else {
                                    control_mode = ControlMode::ManualRPM;
                                    overrides[fan_idx] = speed;
                                    backend->set_fan_target_speed(fan_idx, speed);
                                    overrides_dirty = true;
                                    response = "OK";
                                }
                            } else {
                                response = "ERR Fan not found";
                            }
                        } else if (cmd == "SETALL" && parts.size() >= 2) {
                            float speed;
                            const auto fans = backend->get_all_fans();
                            if (!safe_stof(parts[1], speed) || fans.empty() ||
                                !std::all_of(fans.begin(), fans.end(), [speed](const FanInfo& fan) {
                                    return valid_fan_speed(fan, speed);
                                })) {
                                response = "ERR Invalid argument";
                            } else {
                                control_mode = ControlMode::ManualRPM;
                                for (const auto& fan : fans) {
                                    overrides[fan.index] = speed;
                                    backend->set_fan_target_speed(fan.index, speed);
                                }
                                overrides_dirty = true;
                                response = "OK";
                            }
                        } else if (cmd == "AUTO" && parts.size() >= 2) {
                            uint32_t fan_idx;
                            if (!parse_fan_index(parts[1], fan_idx) || !detected_fan(*backend, fan_idx)) {
                                response = "ERR Invalid argument";
                            } else {
                                bool ok = backend->set_fan_manual_mode(fan_idx, false);
                                overrides.erase(fan_idx);
                                overrides_dirty = true;
                                if (overrides.empty()) {
                                    control_mode = ControlMode::Auto;
                                }
                                response = ok ? "OK" : "ERR Failed to set auto mode";
                            }
                        } else if (cmd == "AUTOALL") {
                            bool ok = true;
                            auto fans = backend->get_all_fans();
                            for (const auto& fan : fans) {
                                ok = backend->set_fan_manual_mode(fan.index, false) && ok;
                            }
                            for (auto& [idx, _] : overrides) {
                                ok = backend->set_fan_manual_mode(idx, false) && ok;
                            }
                            overrides.clear();
                            overrides_dirty = true;
                            control_mode = ControlMode::Auto;
                            response = ok ? "OK" : "ERR Failed to set auto mode";
                        } else if (cmd == "MODE" && parts.size() >= 2) {
                            if (parts[1] == "AUTO") {
                                bool ok = true;
                                auto fans = backend->get_all_fans();
                                for (const auto& fan : fans) {
                                    ok = backend->set_fan_manual_mode(fan.index, false) && ok;
                                }
                                overrides.clear();
                                overrides_dirty = true;
                                control_mode = ControlMode::Auto;
                                response = ok ? "OK" : "ERR Failed to set auto mode";
                            } else if (parts[1] == "MANUAL") {
                                control_mode = ControlMode::ManualRPM;
                                response = "OK";
                            } else if (parts[1] == "TEMP" && parts.size() >= 3) {
                                float temp;
                                if (!safe_stof(parts[2], temp)) {
                                    response = "ERR Invalid argument";
                                } else {
                                    target_temperature = std::clamp(
                                        temp,
                                        MIN_TARGET_TEMPERATURE_C,
                                        MAX_TARGET_TEMPERATURE_C
                                    );
                                    control_mode = ControlMode::AutoTemp;
                                    last_temperature_control = 0;
                                    response = "OK";
                                }
                            } else {
                                response = "ERR Invalid mode";
                            }
                        } else if (cmd == "HEARTBEAT") {
                            response = "OK";
                        } else if (cmd == "VERSION") {
                            response = "VERSION " + std::string(APP_VERSION);
                        } else if (cmd == "MODESTATUS") {
                            response = "MODE " + std::string(control_mode_to_string(control_mode)) + " " +
                                std::to_string(target_temperature) + " " +
                                std::to_string(last_hottest_temperature) + " " +
                                std::to_string(last_auto_temperature_rpm);
                        } else if (cmd == "CONFIG") {
                            response = "CONFIG " + std::to_string(MIN_TARGET_TEMPERATURE_C) + " " +
                                std::to_string(MAX_TARGET_TEMPERATURE_C) + " " +
                                std::to_string(DEFAULT_TARGET_TEMPERATURE_C) + " " +
                                std::to_string(MIN_USABLE_TEMPERATURE_C) + " " +
                                std::to_string(MAX_USABLE_TEMPERATURE_C);
                        } else if (cmd == "FANS") {
                            auto fans = backend->get_all_fans();
                            response = "FANS " + std::to_string(fans.size());
                            response.reserve(fans.size() * 64 + 16);
                            for (const auto& fan : fans) {
                                float target = fan.target_speed;
                                auto it = overrides.find(fan.index);
                                if (it != overrides.end()) {
                                    target = it->second;
                                }
                                response += "\n" + std::to_string(fan.index) + " " +
                                    std::to_string((int)fan.current_speed) + " " +
                                    std::to_string((int)fan.min_speed) + " " +
                                    std::to_string((int)fan.max_speed) + " " +
                                    std::to_string((int)target) + " " +
                                    std::to_string(fan.manual_mode ? 1 : 0);
                            }
                        } else if (cmd == "TEMPS") {
                            if (temperature_response.empty()) {
                                format_temperatures(cached_temperatures, temperature_response);
                            }
                            write(it->fd, temperature_response.data(), temperature_response.size());
                        } else if (cmd == "STATUS") {
                            response = "STATUS " + std::to_string(overrides.size());
                            for (auto& [idx, speed] : overrides) {
                                response += "\n" + std::to_string(idx) + " " + std::to_string((int)speed);
                            }
                        } else if (cmd == "QUIT") {
                            response = "BYE";
                            disconnected = true;
                        } else if (cmd == "SHUTDOWN") {
                            response = "OK";
                            // Revert all fans
                            for (auto& [idx, _] : overrides) {
                                backend->set_fan_manual_mode(idx, false);
                            }
                            overrides.clear();
                            g_running = false;
                        } else {
                            response = "ERR Unknown command";
                        }

                        if (!response.empty()) {
                            response += "\n";
                            write(it->fd, response.data(), response.size());
                        }

                        if (disconnected) break;
                    }
                } else {
                    disconnected = true;
                }
            }

            if (disconnected) {
                close(it->fd);
                it = clients.erase(it);
            } else {
                ++it;
            }
        }

        // --- Temperature cache refresh (every 2 seconds) ---
        if (!power.sleeping && now - last_temperature_cache >= static_cast<uint64_t>(AUTO_TEMPERATURE_INTERVAL_MS)) {
            last_temperature_cache = now;
            cached_temperatures = backend->get_all_temperatures();
            temperature_response.clear();
            last_hottest_temperature = hottest_temperature(cached_temperatures);
        }

        // --- Auto temperature control (every 2 seconds) ---
        if (control_mode == ControlMode::AutoTemp &&
            (now - last_temperature_control >= static_cast<uint64_t>(AUTO_TEMPERATURE_INTERVAL_MS)))
        {
            last_temperature_control = now;
            auto fans = backend->get_all_fans();
            
            if (last_hottest_temperature > 0.0f && !fans.empty()) {
                float min_speed = common_min_speed(fans);
                float max_speed = common_max_speed(fans);
                last_auto_temperature_rpm = rpm_for_temperature(
                    last_hottest_temperature,
                    target_temperature,
                    min_speed,
                    max_speed
                );
                for (const auto& fan : fans) {
                    overrides[fan.index] = last_auto_temperature_rpm;
                }
                overrides_dirty = true;
            }
        }

        // --- Reconciliation (every 300ms, only if dirty) ---
        if (overrides_dirty && now - last_reconciliation >= RECONCILIATION_INTERVAL_MS) {
            last_reconciliation = now;
            for (auto& [fan_idx, target_speed] : overrides) {
                bool ok = backend->set_fan_target_speed(fan_idx, target_speed);
                if (!ok) {
                    std::cerr << "reconcile: fan " << fan_idx << " -> " << target_speed
                              << " RPM [FAIL]\n";
                }
            }
            overrides_dirty = false;
        }

        std::this_thread::sleep_for(std::chrono::milliseconds(10));
    }

    // Cleanup all fans on exit
    power.retry_releases();
    for (auto& [idx, _] : overrides) {
        backend->set_fan_manual_mode(idx, false);
    }
    overrides.clear();

    for (auto& c : clients) close(c.fd);
    close(server_fd);
    unlink(DAEMON_SOCKET_PATH);

    if (power_source) CFRunLoopRemoveSource(CFRunLoopGetCurrent(), power_source, kCFRunLoopDefaultMode);
    if (power_notifier != IO_OBJECT_NULL) IODeregisterForSystemPower(&power_notifier);
    if (power.connection != IO_OBJECT_NULL) IOServiceClose(power.connection);
    if (power_port) IONotificationPortDestroy(power_port);

    return 0;
}
