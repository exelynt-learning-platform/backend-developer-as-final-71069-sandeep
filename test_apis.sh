#!/bin/bash

# ==============================================================================
# RESOURCE BOOKING SYSTEM - API TESTING SCRIPT
# ==============================================================================
# Set output formatting
GREEN='\033[0;32m'
NC='\033[0m'
BOLD='\033[1m'

echo -e "${BOLD}1. Authenticating Users...${NC}"

# 1. Login as Admin
echo "Logging in as admin@example.com..."
ADMIN_LOGIN_RESP=$(curl -s -X POST http://localhost:8080/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email": "admin@example.com", "password": "Admin@123"}')

ADMIN_TOKEN="Bearer $(echo $ADMIN_LOGIN_RESP | grep -o '"accessToken":"[^"]*' | grep -o '[^"]*$')"
echo -e "${GREEN}Admin Token acquired successfully.${NC}"

# 2. Login as Regular User
echo "Logging in as user@example.com..."
USER_LOGIN_RESP=$(curl -s -X POST http://localhost:8080/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email": "user@example.com", "password": "User@123"}')

USER_TOKEN="Bearer $(echo $USER_LOGIN_RESP | grep -o '"accessToken":"[^"]*' | grep -o '[^"]*$')"
echo -e "${GREEN}User Token acquired successfully.${NC}"

echo -e "\n${BOLD}2. Testing Resource CRUD & RBAC...${NC}"

# 3. Create resource as Admin
echo "Creating a new Resource (Admin)..."
CREATE_RES_RESP=$(curl -s -X POST http://localhost:8080/api/resources \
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
echo "Response: $CREATE_RES_RESP"

# Get Resource ID
RES_ID=$(echo $CREATE_RES_RESP | grep -o '"id":[0-9]*' | grep -o '[0-9]*')

# 4. Try to create resource as User (Should fail with 403)
echo "Attempting to create resource as User (Expected: 403 Forbidden)..."
curl -w "\nHTTP Status: %{http_code}\n" -s -X POST http://localhost:8080/api/resources \
  -H "Authorization: $USER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Hack Room",
    "type": "ROOM",
    "price": 200.00,
    "available": true
  }'

# 5. Get all resources
echo "Getting all resources (User)..."
curl -s -X GET http://localhost:8080/api/resources -H "Authorization: $USER_TOKEN" | json_pp 2>/dev/null || curl -s -X GET http://localhost:8080/api/resources -H "Authorization: $USER_TOKEN"

echo -e "\n${BOLD}3. Testing Reservations & Overlap Restrictions...${NC}"

# 6. Create reservation as User
# Sets start time to tomorrow at 10:00 AM
START_TIME="$(date -d "+1 day" +"%Y-%m-%dT10:00:00")"
END_TIME="$(date -d "+1 day" +"%Y-%m-%dT12:00:00")"

echo "Creating reservation for Resource ID $RES_ID from $START_TIME to $END_TIME..."
CREATE_RESERV_RESP=$(curl -s -X POST http://localhost:8080/api/reservations \
  -H "Authorization: $USER_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{
    \"resourceId\": $RES_ID,
    \"startTime\": \"$START_TIME\",
    \"endTime\": \"$END_TIME\"
  }")
echo "Response: $CREATE_RESERV_RESP"

# Get Reservation ID
RESERV_ID=$(echo $CREATE_RESERV_RESP | grep -o '"id":[0-9]*' | grep -o '[0-9]*')

# 7. Try to double-book (Should fail with 409)
OVERLAP_START="$(date -d "+1 day" +"%Y-%m-%dT10:30:00")"
OVERLAP_END="$(date -d "+1 day" +"%Y-%m-%dT11:30:00")"

echo "Attempting overlapping booking (Expected: 409 Conflict)..."
curl -w "\nHTTP Status: %{http_code}\n" -s -X POST http://localhost:8080/api/reservations \
  -H "Authorization: $USER_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{
    \"resourceId\": $RES_ID,
    \"startTime\": \"$OVERLAP_START\",
    \"endTime\": \"$OVERLAP_END\"
  }"

# 8. Try to delete resource with active reservation (Should fail with 409)
echo "Attempting to delete resource with active booking (Expected: 409 Conflict)..."
curl -w "\nHTTP Status: %{http_code}\n" -s -X DELETE http://localhost:8080/api/resources/$RES_ID \
  -H "Authorization: $ADMIN_TOKEN"

# 9. Get user's own reservations (with pagination and sorting)
echo "Querying own reservations sorted by price descending..."
curl -s -X GET "http://localhost:8080/api/reservations?page=0&size=10&sort=price,desc" \
  -H "Authorization: $USER_TOKEN" | json_pp 2>/dev/null || curl -s -X GET "http://localhost:8080/api/reservations?page=0&size=10&sort=price,desc" -H "Authorization: $USER_TOKEN"

# 10. Admin cancels reservation
echo "Admin cancelling reservation ID $RESERV_ID..."
curl -s -X PUT http://localhost:8080/api/reservations/$RESERV_ID \
  -H "Authorization: $ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"status": "CANCELLED"}'

# 11. Delete resource after cancellation
echo "Deleting resource ID $RES_ID after cancellation (Expected: 204 No Content)..."
curl -w "\nHTTP Status: %{http_code}\n" -s -X DELETE http://localhost:8080/api/resources/$RES_ID \
  -H "Authorization: $ADMIN_TOKEN"

echo -e "\n${GREEN}Testing flow script setup complete.${NC}"
