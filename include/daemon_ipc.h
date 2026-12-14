#pragma once

#include <cstdint>
#include <sys/types.h>
#include <string>
#include <vector>

namespace vent {

constexpr const char* APP_VERSION = "1.3.12-beta.1";
bool daemon_peer_allowed(int fd, uid_t console_uid, bool root_only);
constexpr const char* DAEMON_RUNTIME_DIR = "/var/run/vent";
constexpr const char* DAEMON_SOCKET_PATH = "/var/run/vent/ventd.sock";
constexpr const char* DAEMON_PID_PATH = "/var/run/vent/ventd.pid";
constexpr int RECONCILIATION_INTERVAL_MS = 300;
constexpr int HEARTBEAT_INTERVAL_MS = 2000;
constexpr int MAX_FANS = 16;

struct TemperatureInfo;
void format_temperatures(const std::vector<TemperatureInfo>& temperatures, std::string& response);

std::vector<std::string> split_command(const std::string& s);

} // namespace vent
