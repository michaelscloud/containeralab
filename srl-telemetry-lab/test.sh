#!/usr/bin/env bash
# =============================================================================
# ContainerLab Telemetry Lab — Traffic Generator
# =============================================================================
# Generates iperf3 traffic between clients to light up Grafana dashboards.
#
# Usage:
#   bash generate-traffic.sh              # uses defaults
#   DURATION=120 BANDWIDTH=10M bash generate-traffic.sh
#   BANDWIDTH=10M PROTOCOL=tcp bash generate-traffic.sh
# =============================================================================

set -euo pipefail

# --- Configuration (override via env vars) ------------------------------------
DURATION="${DURATION:-60}"       # seconds
BANDWIDTH="${BANDWIDTH:-10M}"    # iperf3 bandwidth (e.g. 10M, 50M, 100M)
PROTOCOL="${PROTOCOL:-udp}"      # udp or tcp

# Client IPs on the data plane (eth1)
CLIENT1_IP="172.17.0.1"
CLIENT2_IP="172.17.0.2"
CLIENT3_IP="172.17.0.3"

# --- Colours ------------------------------------------------------------------
GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
info()  { echo -e "${GREEN}[INFO]${NC}  $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }

# --- Start iperf3 servers if not already running ------------------------------
info "Starting iperf3 servers on client2 and client3..."
docker exec client2 ss -tlnp | grep -q 5201 || docker exec -d client2 iperf3 -s
docker exec client3 ss -tlnp | grep -q 5201 || docker exec -d client3 iperf3 -s
sleep 2

# --- Run traffic --------------------------------------------------------------
info "Generating ${PROTOCOL^^} traffic at ${BANDWIDTH} for ${DURATION}s..."
info "  client1 -> client2 (${CLIENT1_IP} -> ${CLIENT2_IP})"
info "  client1 -> client3 (${CLIENT1_IP} -> ${CLIENT3_IP})"
info ""
info "Watch your Grafana dashboard at http://localhost:3000"
info ""

if [[ "$PROTOCOL" == "udp" ]]; then
    docker exec client1 iperf3 -c "${CLIENT2_IP}" -t "${DURATION}" -u -b "${BANDWIDTH}" &
    docker exec client1 iperf3 -c "${CLIENT3_IP}" -t "${DURATION}" -u -b "${BANDWIDTH}" &
    wait
else
    docker exec client1 iperf3 -c "${CLIENT2_IP}" -t "${DURATION}" -M 1400 &
    docker exec client1 iperf3 -c "${CLIENT3_IP}" -t "${DURATION}" -M 1400 &
    wait
fi

info "Traffic generation complete."