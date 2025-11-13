APP_URL="${APP_URL:-http://localhost:5000}"
DURATION="${1:-300}"  # Default 5 minutes
CONCURRENCY="${2:-50}"  # Default 50 concurrent requests

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}       Load Generator - Populating Dashboard${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo "Configuration:"
echo "  Target:      ${APP_URL}"
echo "  Duration:    ${DURATION} seconds"
echo "  Concurrency: ${CONCURRENCY} requests"
echo ""

# Check if app is reachable
echo -n "Checking app connectivity... "
if curl -s -f "${APP_URL}/" > /dev/null 2>&1; then
    echo -e "${GREEN}OK${NC}"
else
    echo -e "${RED}FAILED${NC}"
    echo "Cannot reach ${APP_URL}"
    exit 1
fi

echo ""
echo -e "${GREEN}Starting load generation...${NC}"
echo "This will generate traffic for ${DURATION} seconds"
echo "Press Ctrl+C to stop early"
echo ""

# Counter for tracking requests
TOTAL_REQUESTS=0
START_TIME=$(date +%s)

# Function to make requests
generate_load() {
    local endpoint=$1
    local weight=$2
    
    for ((i=0; i<$weight; i++)); do
        curl -s -o /dev/null -w "%{http_code}\n" "${APP_URL}${endpoint}" > /dev/null 2>&1 &
        ((TOTAL_REQUESTS++))
    done
}

# Continuous load generation
echo "Phase 1: Warming up (30 seconds)..."
phase_start=$(date +%s)
while [ $(($(date +%s) - phase_start)) -lt 30 ]; do
    generate_load "/" 10
    generate_load "/health" 5
    generate_load "/load" 2
    sleep 0.5
done

echo -e "${YELLOW}Phase 2: Normal load (60 seconds)...${NC}"
phase_start=$(date +%s)
while [ $(($(date +%s) - phase_start)) -lt 60 ]; do
    generate_load "/" 15
    generate_load "/health" 8
    generate_load "/load" 3
    sleep 0.3
done

echo -e "${YELLOW}Phase 3: High load - CPU stress (45 seconds)...${NC}"
phase_start=$(date +%s)
while [ $(($(date +%s) - phase_start)) -lt 45 ]; do
    generate_load "/" 20
    generate_load "/health" 10
    generate_load "/load" 15  # Heavy CPU load
    sleep 0.2
done

echo -e "${GREEN}Phase 4: Recovery period (30 seconds)...${NC}"
phase_start=$(date +%s)
while [ $(($(date +%s) - phase_start)) -lt 30 ]; do
    generate_load "/" 10
    generate_load "/health" 5
    generate_load "/load" 1
    sleep 0.5
done

echo -e "${YELLOW}Phase 5: Spike pattern (30 seconds)...${NC}"
phase_start=$(date +%s)
while [ $(($(date +%s) - phase_start)) -lt 30 ]; do
    # Burst
    generate_load "/" 30
    generate_load "/health" 15
    generate_load "/load" 10
    sleep 2
    # Quiet
    generate_load "/" 5
    generate_load "/health" 2
    sleep 2
done

echo -e "${YELLOW}Phase 6: Sustained high load (60 seconds)...${NC}"
phase_start=$(date +%s)
while [ $(($(date +%s) - phase_start)) -lt 60 ]; do
    generate_load "/" 25
    generate_load "/health" 12
    generate_load "/load" 8
    sleep 0.2
done

echo -e "${GREEN}Phase 7: Cool down (remaining time)...${NC}"
END_TIME=$((START_TIME + DURATION))
while [ $(date +%s) -lt $END_TIME ]; do
    generate_load "/" 8
    generate_load "/health" 4
    generate_load "/load" 1
    sleep 0.8
done

# Wait for background jobs to finish
echo ""
echo -n "Waiting for pending requests to complete..."
wait
echo -e " ${GREEN}Done${NC}"

ELAPSED=$(($(date +%s) - START_TIME))
RPS=$((TOTAL_REQUESTS / ELAPSED))

echo ""
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}Load Generation Complete!${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo "Statistics:"
echo "  Total Requests:  ${TOTAL_REQUESTS}"
echo "  Duration:        ${ELAPSED} seconds"
echo "  Avg Request Rate: ~${RPS} req/s"
echo ""
echo -e "${GREEN}Your Grafana dashboard should now be populated with data!${NC}"
echo ""
echo "Access Grafana at: http://localhost:3000"
echo "  Username: admin"
echo "  Password: admin"
echo ""
echo "Navigate to: Dashboards → Observability Stack Dashboard"
echo ""
