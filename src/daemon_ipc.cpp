#include "daemon_ipc.h"
#include "smc_types.h"

namespace vent {

void format_temperatures(const std::vector<TemperatureInfo>& temperatures, std::string& response) {
    response.clear();
    response.reserve(temperatures.size() * 32 + 16);
    response += "TEMPS ";
    response += std::to_string(temperatures.size());
    for (const auto& temperature : temperatures) {
        response += '\n';
        response += temperature.key;
        response += ' ';
        response += std::to_string(temperature.value);
    }
    response += '\n';
}

std::vector<std::string> split_command(const std::string& s) {
    std::vector<std::string> parts;
    std::string current;
    for (char c : s) {
        if (c == ' ' || c == '\n' || c == '\r' || c == '\t') {
            if (!current.empty()) {
                parts.push_back(current);
                current.clear();
            }
        } else {
            current += c;
        }
    }
    if (!current.empty()) parts.push_back(current);
    return parts;
}

} // namespace vent
