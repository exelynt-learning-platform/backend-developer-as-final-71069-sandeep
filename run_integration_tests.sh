#!/bin/bash

# ==============================================================================
# RESOURCE BOOKING SYSTEM - END-TO-END INTEGRATION TEST SUITE
# ==============================================================================

# Formatting Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m'
BOLD='\033[1m'

PORT=8080
APP_URL="http://localhost:$PORT"
SERVER_PID=""

# Assert function
# Arguments: $1 = Test Description, $2 = Actual Status, $3 = Expected Status
assert_status() {
    local desc="$1"
    local actual="$2"
    local expected="$3"
    
    if [ "$actual" == "$expected" ]; then
        echo -e "  [${GREEN}PASS${NC}] $desc (HTTP Status: $actual)"
    else
        echo -e "  [${RED}FAIL${NC}] $desc"
        echo -e "         Expected: $expected, Got: $actual"
        cleanup_and_exit 1
    fi
}

cleanup_and_exit() {
    local exit_code=$1
    if [ -n "$SERVER_PID" ]; then
        echo -e "\n${BLUE}Shutting down Spring Boot application (PID: $SERVER_PID)...${NC}"
        kill -9 $SERVER_PID 2>/dev/null
        fuser -k -n tcp $PORT 2>/dev/null || true
    fi
    exit $exit_code
}

# Ensure Port 8080 is clear
echo -e "${BLUE}Checking if port $PORT is clear...${NC}"
fuser -k -n tcp $PORT 2>/dev/null || true

# Start the Spring Boot Application
echo -e "${BLUE}Starting Spring Boot Application in the background...${NC}"
mvn spring-boot:run > spring_boot_test_run.log 2>&1 &
SERVER_PID=$!

# Wait for Spring Boot to be online
echo -e "${YELLOW}Waiting for server to start on $APP_URL...${NC}"
timeout=45
while [ $timeout -gt 0 ]; do
    if curl -s "$APP_URL/v3/api-docs" > /dev/null; then
        echo -e "${GREEN}Spring Boot server is ONLINE!${NC}"
        break
    fi
    sleep 1
    let timeout=timeout-1
done

if [ $timeout -eq 0 ]; then
    echo -e "${RED}Error: Server failed to start within 45 seconds.${NC}"
    echo "Check spring_boot_test_run.log for details."
    cleanup_and_exit 1
fi

echo -e "\n======================================================================"
echo -e "${BOLD}                     RUNNING INTEGRATION TESTS                         ${NC}"
echo -e "======================================================================\n"

# ------------------------------------------------------------------------------
# 1. Login Scenarios
# ------------------------------------------------------------------------------
echo -e "${BOLD}1. Authentication Tests:${NC}"

# Admin Login
ADMIN_LOGIN_RESP=$(curl -s -w "\n%{http_code}" -X POST "$APP_URL/api/auth/login" \
  -H "Content-Type: application/json" \
  -d '{"email": "admin@example.com", "password": "Admin@123"}')
ADMIN_LOGIN_STATUS=$(echo "$ADMIN_LOGIN_RESP" | tail -n1)
ADMIN_LOGIN_BODY=$(echo "$ADMIN_LOGIN_RESP" | sed '$d')

assert_status "Admin Login with valid credentials" "$ADMIN_LOGIN_STATUS" "200"

# Parse Admin Token
ADMIN_TOKEN="Bearer $(echo "$ADMIN_LOGIN_BODY" | grep -o '"accessToken":"[^"]*' | grep -o '[^"]*$')"

# User Login
USER_LOGIN_RESP=$(curl -s -w "\n%{http_code}" -X POST "$APP_URL/api/auth/login" \
  -H "Content-Type: application/json" \
  -d '{"email": "user@example.com", "password": "User@123"}')
USER_LOGIN_STATUS=$(echo "$USER_LOGIN_RESP" | tail -n1)
USER_LOGIN_BODY=$(echo "$USER_LOGIN_RESP" | sed '$d')

assert_status "User Login with valid credentials" "$USER_LOGIN_STATUS" "200"

# Parse User Token
USER_TOKEN="Bearer $(echo "$USER_LOGIN_BODY" | grep -o '"accessToken":"[^"]*' | grep -o '[^"]*$')"

# Invalid Login
INVALID_LOGIN_RESP=$(curl -s -w "\n%{http_code}" -X POST "$APP_URL/api/auth/login" \
  -H "Content-Type: application/json" \
  -d '{"email": "user@example.com", "password": "WrongPassword"}')
INVALID_LOGIN_STATUS=$(echo "$INVALID_LOGIN_RESP" | tail -n1)

assert_status "Login failure with invalid password" "$INVALID_LOGIN_STATUS" "401"


# ------------------------------------------------------------------------------
# 2. Resource & RBAC Scenarios
# ------------------------------------------------------------------------------
echo -e "\n${BOLD}2. Resource CRUD & RBAC Permission Tests:${NC}"

# Get resources anonymous
ANON_RES_RESP=$(curl -s -w "\n%{http_code}" -X GET "$APP_URL/api/resources")
ANON_RES_STATUS=$(echo "$ANON_RES_RESP" | tail -n1)
assert_status "Accessing resources without JWT (Anonymous)" "$ANON_RES_STATUS" "401"

# Create resource - Restricted (USER Role)
USER_CREATE_RES_RESP=$(curl -s -w "\n%{http_code}" -X POST "$APP_URL/api/resources" \
  -H "Authorization: $USER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"name": "Hack Room", "type": "ROOM", "price": 200.00, "available": true}')
USER_CREATE_RES_STATUS=$(echo "$USER_CREATE_RES_RESP" | tail -n1)
assert_status "Creating resource as standard USER (Should be denied)" "$USER_CREATE_RES_STATUS" "403"

# Create resource - Success (ADMIN Role)
ADMIN_CREATE_RES_RESP=$(curl -s -w "\n%{http_code}" -X POST "$APP_URL/api/resources" \
  -H "Authorization: $ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Executive Boardroom",
    "description": "Premium 15-person conference room",
    "type": "ROOM",
    "location": "Pune",
    "price": 800.00,
    "available": true
  }')
ADMIN_CREATE_RES_STATUS=$(echo "$ADMIN_CREATE_RES_RESP" | tail -n1)
ADMIN_CREATE_RES_BODY=$(echo "$ADMIN_CREATE_RES_RESP" | sed '$d')
assert_status "Creating resource as ADMIN" "$ADMIN_CREATE_RES_STATUS" "201"

# Extract Created Resource ID
RESOURCE_ID=$(echo "$ADMIN_CREATE_RES_BODY" | grep -o '"id":[0-9]*' | grep -o '[0-9]*')
echo "  [INFO] Created Resource ID: $RESOURCE_ID"


# ------------------------------------------------------------------------------
# 3. Reservation Scenarios
# ------------------------------------------------------------------------------
echo -e "\n${BOLD}3. Reservation Creation & Validation Tests:${NC}"

# Successful Reservation Start/End times
START_TIME="$(date -d "+1 day" +"%Y-%m-%dT10:00:00")"
END_TIME="$(date -d "+1 day" +"%Y-%m-%dT12:00:00")"

CREATE_RESERV_RESP=$(curl -s -w "\n%{http_code}" -X POST "$APP_URL/api/reservations" \
  -H "Authorization: $USER_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{
    \"resourceId\": $RESOURCE_ID,
    \"startTime\": \"$START_TIME\",
    \"endTime\": \"$END_TIME\"
  }")
CREATE_RESERV_STATUS=$(echo "$CREATE_RESERV_RESP" | tail -n1)
CREATE_RESERV_BODY=$(echo "$CREATE_RESERV_RESP" | sed '$d')
assert_status "Creating standard reservation (2 hours @ 800/hr = 1600)" "$CREATE_RESERV_STATUS" "201"

# Verify calculated price matches rate * hours
RESERV_PRICE=$(echo "$CREATE_RESERV_BODY" | grep -o '"price":[0-9]*\.[0-9]*' | grep -o '[0-9]*\.[0-9]*')
if [ "$RESERV_PRICE" == "1600.00" ]; then
    echo -e "  [${GREEN}PASS${NC}] Price correctly calculated as: $RESERV_PRICE"
else
    echo -e "  [${RED}FAIL${NC}] Price calculation error! Expected 1600.00 but got: $RESERV_PRICE"
    cleanup_and_exit 1
fi

# Extract Reservation ID
RESERV_ID=$(echo "$CREATE_RESERV_BODY" | grep -o '"id":[0-9]*' | grep -o '[0-9]*')
echo "  [INFO] Created Reservation ID: $RESERV_ID"

# Validation check: Past start time
PAST_START="$(date -d "-1 day" +"%Y-%m-%dT10:00:00")"
PAST_END="$(date -d "-1 day" +"%Y-%m-%dT12:00:00")"
PAST_RESERV_RESP=$(curl -s -w "\n%{http_code}" -X POST "$APP_URL/api/reservations" \
  -H "Authorization: $USER_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{
    \"resourceId\": $RESOURCE_ID,
    \"startTime\": \"$PAST_START\",
    \"endTime\": \"$PAST_END\"
  }")
PAST_RESERV_STATUS=$(echo "$PAST_RESERV_RESP" | tail -n1)
assert_status "Rejecting reservation with past start time" "$PAST_RESERV_STATUS" "400"

# Validation check: End time before start time
INV_START="$(date -d "+1 day" +"%Y-%m-%dT12:00:00")"
INV_END="$(date -d "+1 day" +"%Y-%m-%dT10:00:00")"
INV_RESERV_RESP=$(curl -s -w "\n%{http_code}" -X POST "$APP_URL/api/reservations" \
  -H "Authorization: $USER_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{
    \"resourceId\": $RESOURCE_ID,
    \"startTime\": \"$INV_START\",
    \"endTime\": \"$INV_END\"
  }")
INV_RESERV_STATUS=$(echo "$INV_RESERV_RESP" | tail -n1)
assert_status "Rejecting reservation with end time before start time" "$INV_RESERV_STATUS" "400"

# Overlap conflict check
OVERLAP_START="$(date -d "+1 day" +"%Y-%m-%dT10:30:00")"
OVERLAP_END="$(date -d "+1 day" +"%Y-%m-%dT11:30:00")"
OVERLAP_RESERV_RESP=$(curl -s -w "\n%{http_code}" -X POST "$APP_URL/api/reservations" \
  -H "Authorization: $USER_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{
    \"resourceId\": $RESOURCE_ID,
    \"startTime\": \"$OVERLAP_START\",
    \"endTime\": \"$OVERLAP_END\"
  }")
OVERLAP_RESERV_STATUS=$(echo "$OVERLAP_RESERV_RESP" | tail -n1)
assert_status "Rejecting overlapping reservation (Double-booking check)" "$OVERLAP_RESERV_STATUS" "409"


# ------------------------------------------------------------------------------
# 4. Resource Deletion Safety Checks
# ------------------------------------------------------------------------------
echo -e "\n${BOLD}4. Resource Deletion Safety & Cascade Tests:${NC}"

# Delete resource with active reservation (Should fail)
DEL_RES_RESP=$(curl -s -w "\n%{http_code}" -X DELETE "$APP_URL/api/resources/$RESOURCE_ID" \
  -H "Authorization: $ADMIN_TOKEN")
DEL_RES_STATUS=$(echo "$DEL_RES_RESP" | tail -n1)
assert_status "Rejecting resource deletion when active bookings exist" "$DEL_RES_STATUS" "409"

# Admin cancels reservation
CANCEL_RESERV_RESP=$(curl -s -w "\n%{http_code}" -X PUT "$APP_URL/api/reservations/$RESERV_ID" \
  -H "Authorization: $ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"status": "CANCELLED"}')
CANCEL_RESERV_STATUS=$(echo "$CANCEL_RESERV_RESP" | tail -n1)
assert_status "Admin successfully cancels reservation ID $RESERV_ID" "$CANCEL_RESERV_STATUS" "200"

# Delete resource after cancellation (Should succeed and cascade delete reservation)
DEL_RES_SUCCESS_RESP=$(curl -s -w "\n%{http_code}" -X DELETE "$APP_URL/api/resources/$RESOURCE_ID" \
  -H "Authorization: $ADMIN_TOKEN")
DEL_RES_SUCCESS_STATUS=$(echo "$DEL_RES_SUCCESS_RESP" | tail -n1)
assert_status "Successfully deleting resource after all bookings are CANCELLED" "$DEL_RES_SUCCESS_STATUS" "204"

echo -e "\n======================================================================"
echo -e "${GREEN}${BOLD}             ALL INTEGRATION TESTS PASSED SUCCESSFULLY!                ${NC}"
echo -e "======================================================================"

cleanup_and_exit 0
