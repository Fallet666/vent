#pragma once

#include <cstdint>
#include <string>
#include <vector>

namespace vent {

constexpr const char* APP_VERSION = "1.3.10";
constexpr const char* DAEMON_SOCKET_PATH = "/tmp/ventd.sock";
constexpr const char* DAEMON_PID_PATH = "/tmp/ventd.pid";
constexpr int RECONCILIATION_INTERVAL_MS = 300;
constexpr int HEARTBEAT_INTERVAL_MS = 2000;
constexpr int MAX_FANS = 16;

struct TemperatureInfo;
void format_temperatures(const std::vector<TemperatureInfo>& temperatures, std::string& response);

std::vector<std::string> split_command(const std::string& s);

} // namespace vent
