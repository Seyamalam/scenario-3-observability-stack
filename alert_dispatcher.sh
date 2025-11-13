#!/bin/bash

##############################################################################
# Alert Dispatcher Script
# 
# This script fetches active alerts from Prometheus API and logs them locally.
# It simulates an alert dispatch system by querying Prometheus alerts endpoint
# and writing structured logs to a file.
#
# Usage: ./alert_dispatcher.sh [OPTIONS]
# Options:
#   -h, --host      Prometheus host (default: localhost)
#   -p, --port      Prometheus port (default: 9090)
#   -i, --interval  Check interval in seconds (default: 30)
#   -l, --log       Log file path (default: ./alerts.log)
#   -o, --once      Run once and exit (default: false, runs continuously)
##############################################################################

# Default configuration
PROMETHEUS_HOST="${PROMETHEUS_HOST:-localhost}"
PROMETHEUS_PORT="${PROMETHEUS_PORT:-9090}"
CHECK_INTERVAL=30
LOG_FILE="./alerts.log"
RUN_ONCE=false

# Color codes for terminal output
RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Parse command line arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    -h|--host)
      PROMETHEUS_HOST="$2"
      shift 2
      ;;
    -p|--port)
      PROMETHEUS_PORT="$2"
      shift 2
      ;;
    -i|--interval)
      CHECK_INTERVAL="$2"
      shift 2
      ;;
    -l|--log)
      LOG_FILE="$2"
      shift 2
      ;;
    -o|--once)
      RUN_ONCE=true
      shift
      ;;
    --help)
      echo "Usage: $0 [OPTIONS]"
      echo "Options:"
      echo "  -h, --host      Prometheus host (default: localhost)"
      echo "  -p, --port      Prometheus port (default: 9090)"
      echo "  -i, --interval  Check interval in seconds (default: 30)"
      echo "  -l, --log       Log file path (default: ./alerts.log)"
      echo "  -o, --once      Run once and exit (default: false)"
      exit 0
      ;;
    *)
      echo "Unknown option: $1"
      echo "Use --help for usage information"
      exit 1
      ;;
  esac
done

PROMETHEUS_URL="http://${PROMETHEUS_HOST}:${PROMETHEUS_PORT}"

# Function to log messages
log_message() {
  local level="$1"
  local message="$2"
  local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
  echo "[${timestamp}] [${level}] ${message}" | tee -a "$LOG_FILE"
}

# Function to check if Prometheus is reachable
check_prometheus() {
  if curl -s -f "${PROMETHEUS_URL}/-/healthy" > /dev/null 2>&1; then
    return 0
  else
    return 1
  fi
}

# Function to fetch and process alerts
fetch_alerts() {
  local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
  
  # Fetch alerts from Prometheus API
  local response=$(curl -s "${PROMETHEUS_URL}/api/v1/alerts")
  
  if [[ $? -ne 0 ]]; then
    log_message "ERROR" "Failed to fetch alerts from Prometheus"
    return 1
  fi
  
  # Check if response is valid JSON
  if ! echo "$response" | jq empty 2>/dev/null; then
    log_message "ERROR" "Invalid JSON response from Prometheus"
    return 1
  fi
  
  # Extract status
  local status=$(echo "$response" | jq -r '.status')
  
  if [[ "$status" != "success" ]]; then
    log_message "ERROR" "Prometheus API returned error status"
    return 1
  fi
  
  # Get alerts data
  local alerts=$(echo "$response" | jq -r '.data.alerts')
  local alert_count=$(echo "$alerts" | jq '. | length')
  
  if [[ $alert_count -eq 0 ]]; then
    echo -e "${GREEN}[${timestamp}] No active alerts${NC}"
    log_message "INFO" "No active alerts"
    return 0
  fi
  
  # Process each alert
  echo -e "${YELLOW}[${timestamp}] Found ${alert_count} active alert(s)${NC}"
  log_message "INFO" "Found ${alert_count} active alert(s)"
  
  echo "$alerts" | jq -c '.[]' | while read -r alert; do
    local alert_name=$(echo "$alert" | jq -r '.labels.alertname')
    local severity=$(echo "$alert" | jq -r '.labels.severity // "unknown"')
    local service=$(echo "$alert" | jq -r '.labels.service // "unknown"')
    local state=$(echo "$alert" | jq -r '.state')
    local active_at=$(echo "$alert" | jq -r '.activeAt')
    local summary=$(echo "$alert" | jq -r '.annotations.summary // "N/A"')
    local description=$(echo "$alert" | jq -r '.annotations.description // "N/A"')
    local value=$(echo "$alert" | jq -r '.value // "N/A"')
    
    # Determine color based on severity
    local color=$NC
    case $severity in
      critical)
        color=$RED
        ;;
      warning)
        color=$YELLOW
        ;;
      *)
        color=$BLUE
        ;;
    esac
    
    # Print to console with colors
    echo -e "${color}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${color}ALERT: ${alert_name}${NC}"
    echo -e "  State:       ${state}"
    echo -e "  Severity:    ${severity}"
    echo -e "  Service:     ${service}"
    echo -e "  Active Since: ${active_at}"
    echo -e "  Value:       ${value}"
    echo -e "  Summary:     ${summary}"
    echo -e "  Description: ${description}"
    echo -e "${color}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    
    # Write structured log entry
    cat << EOF >> "$LOG_FILE"
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
[${timestamp}] ALERT DETECTED
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Alert Name:   ${alert_name}
State:        ${state}
Severity:     ${severity}
Service:      ${service}
Active Since: ${active_at}
Value:        ${value}
Summary:      ${summary}
Description:  ${description}
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

EOF
  done
  
  return 0
}

# Function to fetch alert rules
fetch_alert_rules() {
  local response=$(curl -s "${PROMETHEUS_URL}/api/v1/rules?type=alert")
  
  if [[ $? -ne 0 ]]; then
    log_message "ERROR" "Failed to fetch alert rules from Prometheus"
    return 1
  fi
  
  local status=$(echo "$response" | jq -r '.status')
  
  if [[ "$status" != "success" ]]; then
    log_message "ERROR" "Prometheus API returned error status for rules"
    return 1
  fi
  
  local groups=$(echo "$response" | jq -r '.data.groups')
  local rule_count=$(echo "$groups" | jq '[.[].rules[]] | length')
  
  log_message "INFO" "Loaded ${rule_count} alert rule(s)"
  
  return 0
}

# Main execution
main() {
  echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
  echo -e "${BLUE}   Alert Dispatcher - Prometheus Alert Monitor${NC}"
  echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
  echo ""
  echo "Configuration:"
  echo "  Prometheus URL: ${PROMETHEUS_URL}"
  echo "  Check Interval: ${CHECK_INTERVAL}s"
  echo "  Log File:       ${LOG_FILE}"
  echo "  Mode:           $([ "$RUN_ONCE" = true ] && echo "Single run" || echo "Continuous")"
  echo ""
  
  # Create or clear log file
  echo "# Alert Dispatcher Log" > "$LOG_FILE"
  echo "# Started at: $(date '+%Y-%m-%d %H:%M:%S')" >> "$LOG_FILE"
  echo "# Prometheus URL: ${PROMETHEUS_URL}" >> "$LOG_FILE"
  echo "" >> "$LOG_FILE"
  
  # Check Prometheus connectivity
  echo -n "Checking Prometheus connectivity... "
  if check_prometheus; then
    echo -e "${GREEN}OK${NC}"
    log_message "INFO" "Successfully connected to Prometheus at ${PROMETHEUS_URL}"
  else
    echo -e "${RED}FAILED${NC}"
    log_message "ERROR" "Cannot connect to Prometheus at ${PROMETHEUS_URL}"
    echo "Please ensure Prometheus is running and accessible."
    exit 1
  fi
  
  # Fetch alert rules
  echo -n "Loading alert rules... "
  if fetch_alert_rules; then
    echo -e "${GREEN}OK${NC}"
  else
    echo -e "${YELLOW}WARNING${NC}"
  fi
  
  echo ""
  echo -e "${GREEN}Alert dispatcher is running...${NC}"
  echo "Press Ctrl+C to stop"
  echo ""
  
  # Main monitoring loop
  while true; do
    fetch_alerts
    
    if [[ "$RUN_ONCE" = true ]]; then
      echo ""
      echo "Single run completed. Exiting."
      log_message "INFO" "Alert dispatcher stopped (single run mode)"
      break
    fi
    
    echo ""
    echo "Next check in ${CHECK_INTERVAL} seconds..."
    sleep "$CHECK_INTERVAL"
  done
}

# Trap Ctrl+C to exit gracefully
trap 'echo ""; echo "Shutting down alert dispatcher..."; log_message "INFO" "Alert dispatcher stopped by user"; exit 0' INT TERM

# Check if jq is installed
if ! command -v jq &> /dev/null; then
  echo -e "${RED}Error: jq is not installed${NC}"
  echo "Please install jq to use this script:"
  echo "  Ubuntu/Debian: sudo apt-get install jq"
  echo "  macOS:         brew install jq"
  exit 1
fi

# Check if curl is installed
if ! command -v curl &> /dev/null; then
  echo -e "${RED}Error: curl is not installed${NC}"
  echo "Please install curl to use this script"
  exit 1
fi

# Run main function
main
