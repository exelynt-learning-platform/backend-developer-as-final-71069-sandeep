# Resource Booking System

## 1. Project Overview

The **Resource Booking System** is a secure RESTful backend application built using:

- Java 17+
- Spring Boot 3.x
- Spring Security
- JWT
- BCrypt
- Spring Data JPA / Hibernate
- MySQL or PostgreSQL
- Bean Validation
- Swagger / OpenAPI
- JUnit 5
- Mockito
- Spring Boot Test

The application allows authenticated users to:

- Login using email and password.
- View available resources.
- Create reservations.
- View their own reservations.
- Filter reservations.
- Use pagination and optional sorting.

Administrators have full access to:

- Resources.
- Reservations.
- Reservation status management.

### Critical Security Requirement

A `USER` must never be able to specify another user's ID in a reservation request or access another user's reservations.

The authenticated user's identity must always be obtained from the JWT/Spring Security authentication context.

---

## 2. Functional Requirements

### Authentication

Implement:

```http
POST /api/auth/login
```

The endpoint validates the user's credentials and returns a JWT.

Example request:

```json
{
  "email": "user@example.com",
  "password": "User@123"
}
```

Example response:

```json
{
  "accessToken": "eyJhbGciOiJIUzI1NiJ9...",
  "tokenType": "Bearer",
  "expiresIn": 3600
}
```

### Roles

The application supports:

- `USER`
- `ADMIN`

Recommended Spring Security authorities:

```text
ROLE_USER
ROLE_ADMIN
```

### Permission Matrix

| Operation | USER | ADMIN |
|---|---:|---:|
| Login | Yes | Yes |
| View resources | Yes | Yes |
| Create resource | No | Yes |
| Update resource | No | Yes |
| Delete resource | No | Yes |
| View reservations | Own only | All |
| View reservation by ID | Own only | All |
| Create reservation | Yes | Yes |
| Update reservation | No* | Yes |
| Delete reservation | No* | Yes |
| Cancel own reservation | Optional | Yes |

`*` Follow the final business rules if USER reservation modification/cancellation is explicitly required.

---

# 3. Technology Stack

| Technology | Purpose |
|---|---|
| Java 17+ | Programming language |
| Spring Boot 3.x | Application framework |
| Spring Web | REST APIs |
| Spring Security | Authentication and authorization |
| JWT | Stateless authentication |
| BCrypt | Password hashing |
| Spring Data JPA | Database access |
| Hibernate | ORM |
| MySQL/PostgreSQL | Database |
| Bean Validation | Request validation |
| Springdoc OpenAPI | Swagger documentation |
| JUnit 5 | Testing |
| Mockito | Unit testing |

---

# 4. High-Level Architecture

```text
                    Client
              Postman / Swagger
                      |
                      | JWT Bearer Token
                      v
             Spring Security Filter
                      |
                 JWT Validation
                      |
                      v
                  Controller
                      |
                      v
                   Service
                      |
                      v
                 Repository
                      |
                      v
               MySQL/PostgreSQL
```

---

# 5. Recommended Project Structure

```text
src/main/java/com/example/booking
│
├── config
│   ├── OpenApiConfig.java
│   └── SecurityConfig.java
│
├── controller
│   ├── AuthController.java
│   ├── ResourceController.java
│   └── ReservationController.java
│
├── dto
│   ├── auth
│   │   ├── LoginRequest.java
│   │   └── LoginResponse.java
│   │
│   ├── resource
│   │   ├── ResourceRequest.java
│   │   └── ResourceResponse.java
│   │
│   └── reservation
│       ├── ReservationRequest.java
│       ├── ReservationUpdateRequest.java
│       └── ReservationResponse.java
│
├── entity
│   ├── User.java
│   ├── Resource.java
│   └── Reservation.java
│
├── enums
│   ├── Role.java
│   └── ReservationStatus.java
│
├── repository
│   ├── UserRepository.java
│   ├── ResourceRepository.java
│   └── ReservationRepository.java
│
├── security
│   ├── JwtAuthenticationFilter.java
│   ├── JwtService.java
│   └── CustomUserDetailsService.java
│
├── service
│   ├── AuthService.java
│   ├── ResourceService.java
│   └── ReservationService.java
│
├── exception
│   ├── GlobalExceptionHandler.java
│   ├── ResourceNotFoundException.java
│   ├── ReservationNotFoundException.java
│   ├── UnauthorizedException.java
│   └── ConflictException.java
│
└── BookingApplication.java
```

---

# 6. Database Design

The system requires three primary tables:

```text
users
resources
reservations
```

Relationship:

```text
User 1 -------- N Reservation N -------- 1 Resource
```

---

# 7. User Entity

Suggested database structure:

```text
users
--------------------------------
id
name
email
password
role
enabled
created_at
updated_at
```

Example:

```java
@Entity
@Table(name = "users")
public class User {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false)
    private String name;

    @Column(nullable = false, unique = true)
    private String email;

    @Column(nullable = false)
    private String password;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private Role role;

    @Column(nullable = false)
    private boolean enabled = true;
}
```

Role enum:

```java
public enum Role {
    USER,
    ADMIN
}
```

---

# 8. Resource Entity

A resource represents a bookable item.

Examples:

- Conference room
- Vehicle
- Equipment
- Projector
- Meeting room

Suggested structure:

```text
resources
--------------------------------
id
name
description
type
location
price
available
created_at
updated_at
```

Example:

```java
@Entity
@Table(name = "resources")
public class Resource {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false)
    private String name;

    private String description;

    @Column(nullable = false)
    private String type;

    private String location;

    @Column(nullable = false, precision = 12, scale = 2)
    private BigDecimal price;

    @Column(nullable = false)
    private boolean available = true;
}
```

### Price

Always use:

```java
BigDecimal
```

for monetary values.

Do not use:

```java
double
float
```

for prices.

---

# 9. Reservation Entity

Suggested structure:

```text
reservations
--------------------------------
id
user_id
resource_id
start_time
end_time
price
status
created_at
updated_at
```

Example:

```java
@Entity
@Table(name = "reservations")
public class Reservation {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id", nullable = false)
    private User user;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "resource_id", nullable = false)
    private Resource resource;

    @Column(nullable = false)
    private LocalDateTime startTime;

    @Column(nullable = false)
    private LocalDateTime endTime;

    @Column(nullable = false, precision = 12, scale = 2)
    private BigDecimal price;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private ReservationStatus status;
}
```

Reservation status:

```java
public enum ReservationStatus {
    PENDING,
    CONFIRMED,
    CANCELLED
}
```

---

# 10. JWT Authentication

## Login Flow

```text
POST /api/auth/login
        |
        v
Validate email/password
        |
        v
Find user
        |
        v
BCrypt password verification
        |
        v
Generate JWT
        |
        v
Return token
```

## Request Authentication Flow

```text
Client
  |
  | Authorization: Bearer <JWT>
  v
JwtAuthenticationFilter
  |
  v
Validate JWT
  |
  v
Extract email + role
  |
  v
SecurityContext
  |
  v
Controller
```

---

# 11. BCrypt Password Security

Passwords must never be stored as plain text.

Configure:

```java
@Bean
public PasswordEncoder passwordEncoder() {
    return new BCryptPasswordEncoder();
}
```

During user creation/seed:

```java
String encodedPassword =
        passwordEncoder.encode("User@123");
```

During login:

```java
passwordEncoder.matches(
    request.getPassword(),
    user.getPassword()
);
```

---

# 12. JWT Configuration

Use environment variables.

Example:

```env
JWT_SECRET=your-very-long-secret-key
JWT_EXPIRATION=3600000
```

Application configuration:

```yaml
jwt:
  secret: ${JWT_SECRET}
  expiration: ${JWT_EXPIRATION}
```

Do not hard-code the production JWT secret.

---

# 13. Spring Security Configuration

The application must use stateless authentication.

Example structure:

```java
@Bean
SecurityFilterChain securityFilterChain(HttpSecurity http)
        throws Exception {

    return http
        .csrf(csrf -> csrf.disable())
        .sessionManagement(session ->
            session.sessionCreationPolicy(
                SessionCreationPolicy.STATELESS
            )
        )
        .authorizeHttpRequests(auth -> auth

            .requestMatchers(
                "/api/auth/**",
                "/swagger-ui/**",
                "/v3/api-docs/**"
            ).permitAll()

            .requestMatchers(HttpMethod.GET,
                "/api/resources/**"
            ).hasAnyRole("USER", "ADMIN")

            .requestMatchers("/api/resources/**")
                .hasRole("ADMIN")

            .requestMatchers("/api/reservations/**")
                .authenticated()

            .anyRequest()
                .authenticated()
        )
        .addFilterBefore(
            jwtAuthenticationFilter,
            UsernamePasswordAuthenticationFilter.class
        )
        .build();
}
```

Authorization matcher ordering must be reviewed carefully because Spring Security evaluates rules in order.

---

# 14. Critical Reservation Ownership Rule

The reservation request must NOT accept `userId`.

## Incorrect

```json
{
  "userId": 10,
  "resourceId": 5,
  "startTime": "2026-08-30T10:00:00",
  "endTime": "2026-08-30T12:00:00"
}
```

A malicious user could change:

```json
{
  "userId": 25
}
```

and create a reservation for another user.

## Correct

The request should be:

```json
{
  "resourceId": 5,
  "startTime": "2026-08-30T10:00:00",
  "endTime": "2026-08-30T12:00:00"
}
```

The backend obtains the authenticated user from Spring Security:

```java
Authentication authentication =
        SecurityContextHolder
            .getContext()
            .getAuthentication();

String email = authentication.getName();
```

Then:

```java
User user = userRepository
        .findByEmail(email)
        .orElseThrow(...);

reservation.setUser(user);
```

The client must never control the reservation owner.

---

# 15. API Endpoints

## Authentication

### Login

```http
POST /api/auth/login
```

Request:

```json
{
  "email": "user@example.com",
  "password": "User@123"
}
```

Response:

```json
{
  "accessToken": "JWT_TOKEN",
  "tokenType": "Bearer",
  "expiresIn": 3600
}
```

---

# 16. Resource APIs

## Get All Resources

```http
GET /api/resources
```

Access:

```text
USER
ADMIN
```

Example response:

```json
[
  {
    "id": 1,
    "name": "Conference Room A",
    "description": "Large conference room",
    "type": "ROOM",
    "location": "Pune Office",
    "price": 500.00,
    "available": true
  }
]
```

## Get Resource

```http
GET /api/resources/{id}
```

Access:

```text
USER
ADMIN
```

## Create Resource

```http
POST /api/resources
```

Access:

```text
ADMIN
```

Request:

```json
{
  "name": "Conference Room A",
  "description": "Large conference room",
  "type": "ROOM",
  "location": "Pune Office",
  "price": 500.00,
  "available": true
}
```

Response:

```http
201 Created
```

## Update Resource

```http
PUT /api/resources/{id}
```

Access:

```text
ADMIN
```

## Delete Resource

```http
DELETE /api/resources/{id}
```

Access:

```text
ADMIN
```

Recommended behavior: prevent deletion when active reservations exist, or explicitly define how existing reservations should be handled.

---

# 17. Reservation APIs

## Create Reservation

```http
POST /api/reservations
```

Access:

```text
USER
ADMIN
```

Request:

```json
{
  "resourceId": 1,
  "startTime": "2026-08-30T10:00:00",
  "endTime": "2026-08-30T12:00:00"
}
```

There is no `userId`.

Example response:

```json
{
  "id": 100,
  "resourceId": 1,
  "resourceName": "Conference Room A",
  "startTime": "2026-08-30T10:00:00",
  "endTime": "2026-08-30T12:00:00",
  "price": 1000.00,
  "status": "PENDING"
}
```

---

# 18. Reservation Price

The reservation price should be calculated by the backend.

For example:

```text
Resource price = ₹500/hour
Duration = 2 hours

Reservation price = ₹500 × 2
                  = ₹1,000
```

Do not trust a client-provided reservation price.

Use:

```java
BigDecimal
```

for all monetary calculations.

---

# 19. Reservation Validation

Before creating a reservation:

### Resource exists

If not:

```http
404 Not Found
```

Example:

```json
{
  "code": "RESOURCE_NOT_FOUND",
  "message": "Resource with id 10 not found"
}
```

### Resource available

If not:

```http
409 Conflict
```

### Valid start/end time

Required:

```text
startTime < endTime
```

Invalid example:

```text
startTime = 12:00
endTime   = 10:00
```

Return:

```http
400 Bad Request
```

### Reservation cannot be in the past

Recommended:

```text
startTime >= current time
```

---

# 20. Prevent Overlapping Reservations

The system must prevent double booking.

Example:

```text
Existing reservation:
10:00 - 12:00

Requested reservation:
11:00 - 13:00
```

The requested reservation must be rejected.

Recommended query condition:

```sql
WHERE resource_id = ?
AND status <> 'CANCELLED'
AND start_time < :requestedEnd
AND end_time > :requestedStart
```

If a conflicting reservation exists:

```http
409 Conflict
```

Example:

```json
{
  "code": "RESOURCE_ALREADY_BOOKED",
  "message": "Resource is already booked for the requested time."
}
```

---

# 21. Get Reservations

```http
GET /api/reservations
```

### ADMIN

Returns all reservations.

### USER

Returns only reservations belonging to the authenticated user.

Ownership filtering must happen at the database/query level rather than retrieving every reservation and filtering in Java.

---

# 22. Reservation Repository

Recommended:

```java
public interface ReservationRepository
        extends JpaRepository<Reservation, Long>,
                JpaSpecificationExecutor<Reservation> {
}
```

The application can use JPA Specifications to combine:

- User ownership
- Status
- Minimum price
- Maximum price

---

# 23. Ownership Queries

For USER:

```java
Page<Reservation> findByUserId(
    Long userId,
    Pageable pageable
);
```

For ADMIN:

```java
Page<Reservation> findAll(
    Pageable pageable
);
```

For USER, the authenticated user's ID must always be used.

---

# 24. Reservation Filtering

Supported filters:

- `status`
- `minPrice`
- `maxPrice`

Example:

```http
GET /api/reservations?status=CONFIRMED&minPrice=100&maxPrice=1000
```

All filters can be combined with pagination and sorting:

```http
GET /api/reservations?status=CONFIRMED&minPrice=500&maxPrice=2000&page=0&size=10&sort=price,desc
```

---

# 25. JPA Specification

Use:

```java
JpaSpecificationExecutor<Reservation>
```

to dynamically apply:

```text
status
minPrice
maxPrice
userId
```

For USER:

```text
userId = authenticatedUser.id
```

For ADMIN:

```text
No user restriction
```

This provides a clean implementation for filtering + ownership + pagination.

---

# 26. Pagination

Supported parameters:

```text
page
size
```

Default:

```text
page = 0
size = 10
```

Example:

```http
GET /api/reservations?page=0&size=10
```

Example response:

```json
{
  "content": [
    {
      "id": 1,
      "resourceId": 5,
      "status": "CONFIRMED",
      "price": 1000.00
    }
  ],
  "page": 0,
  "size": 10,
  "totalElements": 25,
  "totalPages": 3
}
```

Implementation:

```java
Pageable pageable =
    PageRequest.of(page, size);
```

Recommended validation:

```text
page >= 0
size > 0
size <= configured maximum
```

---

# 27. Sorting

Sorting is optional.

Examples:

```http
GET /api/reservations?sort=price,desc
```

```http
GET /api/reservations?sort=startTime,asc
```

```http
GET /api/reservations?sort=createdAt,desc
```

Recommended default:

```text
createdAt,desc
```

The application should whitelist allowed sort fields instead of accepting arbitrary property names.

---

# 28. Reservation Status

Supported statuses:

```java
PENDING
CONFIRMED
CANCELLED
```

Recommended transitions:

```text
PENDING
   |
   +----> CONFIRMED
   |
   +----> CANCELLED

CONFIRMED
   |
   +----> CANCELLED
```

Cancelled reservations should not become active again unless explicitly required.

---

# 29. DTO Layer

Do not expose JPA entities directly from controllers.

Use request/response DTOs.

Example:

```java
public record ReservationRequest(

    @NotNull
    Long resourceId,

    @NotNull
    @FutureOrPresent
    LocalDateTime startTime,

    @NotNull
    LocalDateTime endTime

) {}
```

Additional validation must ensure:

```text
startTime < endTime
```

---

# 30. Resource Validation

Example:

```java
public record ResourceRequest(

    @NotBlank
    String name,

    String description,

    @NotBlank
    String type,

    String location,

    @NotNull
    @DecimalMin(value = "0.0", inclusive = false)
    BigDecimal price,

    boolean available

) {}
```

---

# 31. Error Handling

Use:

```java
@RestControllerAdvice
```

Example response:

```json
{
  "timestamp": "2026-08-28T18:00:00",
  "status": 404,
  "code": "RESOURCE_NOT_FOUND",
  "message": "Resource with id 10 not found",
  "path": "/api/resources/10"
}
```

Recommended exceptions:

```text
ResourceNotFoundException
ReservationNotFoundException
UnauthorizedException
ConflictException
ValidationException
```

---

# 32. HTTP Status Codes

| Situation | HTTP Status |
|---|---:|
| Successful GET | 200 |
| Successful POST | 201 |
| Successful PUT | 200 |
| Successful DELETE | 204 |
| Invalid request | 400 |
| Authentication failure | 401 |
| Insufficient permission | 403 |
| Resource not found | 404 |
| Reservation conflict | 409 |
| Unexpected error | 500 |

---

# 33. Authentication vs Authorization

### Authentication

Determines:

> Who is the user?

Handled using JWT.

Return:

```http
401 Unauthorized
```

when:

- Token is missing.
- Token is invalid.
- Token is expired.

### Authorization

Determines:

> What is the user allowed to do?

Example:

```http
POST /api/resources
```

If a USER attempts this:

```http
403 Forbidden
```

---

# 34. Unauthorized Data Access Prevention

Example:

```text
User A → ID 1
User B → ID 2

Reservation 100 → User A
```

User B attempts:

```http
GET /api/reservations/100
```

The API must not return User A's reservation.

It can return:

```http
403 Forbidden
```

or:

```http
404 Not Found
```

depending on the chosen security policy.

The important requirement is:

> User B must never receive User A's reservation data.

---

# 35. Service Layer

Controllers should remain thin.

Controller responsibilities:

```text
Validate request
     ↓
Call service
     ↓
Return response
```

Service responsibilities:

```text
Business rules
     ↓
Ownership checks
     ↓
Validation
     ↓
Repository operations
```

Example:

```java
@Service
@RequiredArgsConstructor
public class ReservationService {

    private final ReservationRepository reservationRepository;
    private final ResourceRepository resourceRepository;
    private final UserRepository userRepository;
}
```

---

# 36. Transaction Management

Reservation creation should be transactional:

```java
@Transactional
public ReservationResponse createReservation(...) {
    ...
}
```

This helps keep related database operations consistent.

---

# 37. Concurrency / Double Booking

Concurrent requests can cause double-booking if two users check availability simultaneously.

Example:

```text
User A → checks availability
User B → checks availability

Both see available

User A → books
User B → books
```

For stronger concurrency protection consider:

- Pessimistic locking
- Database constraints where applicable
- Serializable transactions where justified
- Resource/time-slot locking

At minimum, use transactional reservation creation and an overlap check.

---

# 38. Database Configuration

## MySQL

Environment:

```env
SERVER_PORT=8080

DB_URL=jdbc:mysql://localhost:3306/booking_db
DB_USERNAME=root
DB_PASSWORD=password

JWT_SECRET=change-this-secret
JWT_EXPIRATION=3600000
```

Application:

```yaml
spring:
  datasource:
    url: ${DB_URL}
    username: ${DB_USERNAME}
    password: ${DB_PASSWORD}

  jpa:
    hibernate:
      ddl-auto: update

    properties:
      hibernate:
        format_sql: true
```

For production, prefer:

```text
ddl-auto=validate
```

with Flyway or Liquibase migrations.

---

# 39. PostgreSQL

Environment:

```env
DB_URL=jdbc:postgresql://localhost:5432/booking_db
DB_USERNAME=postgres
DB_PASSWORD=password

JWT_SECRET=change-this-secret
JWT_EXPIRATION=3600000
```

JPA/Hibernate allows the service layer to remain largely database-independent.

---

# 40. Maven Dependencies

The project should include:

```text
spring-boot-starter-web
spring-boot-starter-security
spring-boot-starter-data-jpa
spring-boot-starter-validation
jjwt
mysql-connector-j OR postgresql
springdoc-openapi
spring-boot-starter-test
spring-security-test
```

Recommended Java version:

```xml
<properties>
    <java.version>17</java.version>
</properties>
```

---

# 41. Seed Data

The application must provide seed users.

## ADMIN

```text
Email:    admin@example.com
Password: Admin@123
Role:     ADMIN
```

## USER

```text
Email:    user@example.com
Password: User@123
Role:     USER
```

Passwords must be stored as BCrypt hashes.

Do not store:

```text
Admin@123
User@123
```

as plain text in the database.

---

# 42. Seed Resources

Recommended resources:

```text
Conference Room A
Conference Room B
Company Car
Projector
Meeting Room
```

Example:

```json
{
  "name": "Conference Room A",
  "description": "10-person conference room",
  "type": "ROOM",
  "location": "Pune",
  "price": 500.00,
  "available": true
}
```

---

# 43. Complete API Flow

## Step 1 — Login

```http
POST /api/auth/login
Content-Type: application/json
```

```json
{
  "email": "user@example.com",
  "password": "User@123"
}
```

Response:

```json
{
  "accessToken": "JWT_TOKEN",
  "tokenType": "Bearer"
}
```

---

## Step 2 — Get Resources

```http
GET /api/resources
Authorization: Bearer JWT_TOKEN
```

---

## Step 3 — Create Reservation

```http
POST /api/reservations
Authorization: Bearer JWT_TOKEN
Content-Type: application/json
```

```json
{
  "resourceId": 1,
  "startTime": "2026-08-30T10:00:00",
  "endTime": "2026-08-30T12:00:00"
}
```

Server determines:

```text
JWT
 ↓
user@example.com
 ↓
User ID = 2
 ↓
Reservation.user = User 2
```

The client cannot override the owner.

---

# 44. Filtering + Pagination Example

```http
GET /api/reservations?status=CONFIRMED&minPrice=500&maxPrice=5000&page=0&size=10&sort=price,desc
```

Backend applies:

```text
Authenticated user
        +
Status = CONFIRMED
        +
Price >= 500
        +
Price <= 5000
        +
Pagination
        +
Sorting
```

For ADMIN:

```text
All matching reservations
```

For USER:

```text
Only matching reservations belonging to authenticated user
```

---

# 45. Recommended API Structure

```text
/api
│
├── /auth
│   └── POST /login
│
├── /resources
│   ├── GET /
│   ├── GET /{id}
│   ├── POST /
│   ├── PUT /{id}
│   └── DELETE /{id}
│
└── /reservations
    ├── GET /
    ├── GET /{id}
    ├── POST /
    ├── PUT /{id}
    └── DELETE /{id}
```

---

# 46. Swagger / OpenAPI

Add Springdoc OpenAPI.

Swagger UI should provide:

```text
/swagger-ui/index.html
```

OpenAPI JSON:

```text
/v3/api-docs
```

Swagger should document:

- Authentication API
- Resource APIs
- Reservation APIs
- Request models
- Response models
- Error responses
- JWT Bearer authentication

Configure a Bearer authentication scheme so protected APIs can be tested from Swagger.

---

# 47. Database Indexes

Recommended indexes:

```text
users.email
reservations.user_id
reservations.resource_id
reservations.status
reservations.price
reservations.start_time
reservations.end_time
```

Example:

```sql
CREATE INDEX idx_reservation_user
ON reservations(user_id);

CREATE INDEX idx_reservation_resource
ON reservations(resource_id);

CREATE INDEX idx_reservation_status
ON reservations(status);
```

---

# 48. Unit Testing

## Authentication Tests

```text
✓ Valid login
✓ Invalid password
✓ Unknown user
✓ Disabled user
✓ JWT generation
✓ Password is BCrypt encoded
```

## Resource Tests

```text
✓ Admin creates resource
✓ Admin updates resource
✓ Admin deletes resource
✓ User can view resource
✓ User cannot create resource
✓ User cannot update resource
✓ User cannot delete resource
```

## Reservation Tests

```text
✓ User creates reservation
✓ User identity comes from JWT
✓ userId cannot be supplied to override ownership
✓ Resource not found
✓ Invalid start/end time
✓ Past reservation rejected
✓ Resource unavailable
✓ Overlapping reservation rejected
✓ Reservation price calculated correctly
✓ User sees only own reservations
✓ Admin sees all reservations
```

---

# 49. Security Integration Tests

These tests are mandatory because authorization is a major requirement.

## Test 1 — No JWT

```http
GET /api/resources
```

If resources are protected:

```http
401 Unauthorized
```

## Test 2 — USER accesses ADMIN API

```http
POST /api/resources
```

Expected:

```http
403 Forbidden
```

## Test 3 — USER accesses another user's reservation

```http
GET /api/reservations/{otherUserReservationId}
```

Expected:

```http
403 Forbidden
```

or:

```http
404 Not Found
```

Never return another user's reservation with `200 OK`.

## Test 4 — ADMIN

```http
GET /api/reservations
```

Expected:

```text
All reservations
```

---

# 50. Integration Tests

Use:

```java
@SpringBootTest
@AutoConfigureMockMvc
```

and Spring Security test utilities.

Tests should verify:

- JWT authentication
- Role authorization
- Resource access
- Reservation ownership
- Filtering
- Pagination
- Sorting
- Validation
- Database persistence

---

# 51. Validation Tests

Test:

```text
Missing resourceId
Missing startTime
Missing endTime
Negative price
Zero price
Invalid reservation status
startTime >= endTime
Past start time
Invalid page
Invalid size
Invalid sort field
minPrice > maxPrice
```

Example invalid request:

```json
{
  "resourceId": null,
  "startTime": null,
  "endTime": null
}
```

Expected:

```http
400 Bad Request
```

---

# 52. Recommended Reservation Validation

Reservation creation should validate:

```text
resourceId != null
startTime != null
endTime != null
startTime < endTime
startTime >= current time
resource exists
resource is available
no conflicting reservation exists
```

---

# 53. README Setup

The project README should contain:

```text
1. Project Overview
2. Technology Stack
3. Requirements
4. Project Structure
5. Database Setup
6. Environment Variables
7. Application Configuration
8. How to Run
9. Seed Users
10. API Documentation
11. Authentication
12. API Examples
13. Reservation Rules
14. Filtering
15. Pagination
16. Sorting
17. Testing
18. Error Responses
```

---

# 54. Running the Application

Clone the repository:

```bash
git clone <repository-url>
cd resource-booking-system
```

Build:

```bash
./mvnw clean install
```

Run:

```bash
./mvnw spring-boot:run
```

Application:

```text
http://localhost:8080
```

Swagger:

```text
http://localhost:8080/swagger-ui/index.html
```

---

# 55. Environment Variables

Create `.env.example`:

```env
SERVER_PORT=8080

DB_URL=jdbc:mysql://localhost:3306/booking_db
DB_USERNAME=root
DB_PASSWORD=password

JWT_SECRET=change-this-secret
JWT_EXPIRATION=3600000
```

Do not commit production credentials.

Do not commit:

```text
.env
production database passwords
production JWT secrets
```

---

# 56. HTTP API Summary

| Method | Endpoint | USER | ADMIN |
|---|---|---:|---:|
| POST | `/api/auth/login` | Yes | Yes |
| GET | `/api/resources` | Yes | Yes |
| GET | `/api/resources/{id}` | Yes | Yes |
| POST | `/api/resources` | No | Yes |
| PUT | `/api/resources/{id}` | No | Yes |
| DELETE | `/api/resources/{id}` | No | Yes |
| GET | `/api/reservations` | Own | All |
| GET | `/api/reservations/{id}` | Own | All |
| POST | `/api/reservations` | Yes | Yes |
| PUT | `/api/reservations/{id}` | No | Yes |
| DELETE | `/api/reservations/{id}` | No | Yes |

---

# 57. Definition of Done

## Authentication

- [ ] JWT login implemented
- [ ] JWT validation implemented
- [ ] BCrypt password hashing
- [ ] Stateless authentication
- [ ] Invalid token returns 401
- [ ] Expired token returns 401

## Authorization

- [ ] ADMIN role implemented
- [ ] USER role implemented
- [ ] Admin-only endpoints protected
- [ ] USER cannot perform admin operations
- [ ] USER cannot access another user's reservations

## Resources

- [ ] Create resource
- [ ] Read resource
- [ ] Update resource
- [ ] Delete resource
- [ ] Validation implemented

## Reservations

- [ ] Create reservation
- [ ] View reservation
- [ ] Update reservation
- [ ] Delete/cancel reservation
- [ ] PENDING status
- [ ] CONFIRMED status
- [ ] CANCELLED status
- [ ] Decimal price
- [ ] Start/end validation
- [ ] Resource availability validation
- [ ] Overlap validation
- [ ] JWT-based ownership

## Filtering

- [ ] Status filter
- [ ] Minimum price
- [ ] Maximum price
- [ ] Combined filters

## Pagination

- [ ] `page`
- [ ] `size`
- [ ] Total elements
- [ ] Total pages

## Sorting

- [ ] Optional sorting
- [ ] Sort field validation
- [ ] Ascending/descending

## Database

- [ ] MySQL/PostgreSQL
- [ ] JPA/Hibernate
- [ ] User relationship
- [ ] Resource relationship
- [ ] Reservation relationship
- [ ] Proper indexes

## Error Handling

- [ ] 400
- [ ] 401
- [ ] 403
- [ ] 404
- [ ] 409
- [ ] 500

## Documentation

- [ ] Swagger/OpenAPI
- [ ] README
- [ ] Environment variables
- [ ] Database setup
- [ ] Seed credentials
- [ ] API examples

## Testing

- [ ] Authentication tests
- [ ] RBAC tests
- [ ] Ownership tests
- [ ] Resource CRUD tests
- [ ] Reservation tests
- [ ] Validation tests
- [ ] Filtering tests
- [ ] Pagination tests
- [ ] Sorting tests
- [ ] Integration/security tests

---

# 58. Recommended Implementation Order

Implement the project in this order:

```text
1. Create Spring Boot project
        ↓
2. Configure MySQL/PostgreSQL
        ↓
3. Create User + Role
        ↓
4. Create Resource
        ↓
5. Create Reservation
        ↓
6. Create repositories
        ↓
7. Implement BCrypt
        ↓
8. Implement JWT service
        ↓
9. Implement JWT filter
        ↓
10. Configure Spring Security
        ↓
11. Implement login
        ↓
12. Implement Resource CRUD
        ↓
13. Implement Reservation creation
        ↓
14. Implement ownership protection
        ↓
15. Implement reservation filtering
        ↓
16. Implement pagination
        ↓
17. Implement sorting
        ↓
18. Implement global exception handling
        ↓
19. Add Swagger/OpenAPI
        ↓
20. Add seed data
        ↓
21. Add unit tests
        ↓
22. Add integration/security tests
        ↓
23. Complete README
```

---

# 59. Final Architecture

```text
                    ┌──────────────────────┐
                    │       Client         │
                    │ Postman / Swagger    │
                    └──────────┬───────────┘
                               │
                         JWT Bearer Token
                               │
                               ▼
                    ┌──────────────────────┐
                    │ Spring Security      │
                    │ JWT Filter           │
                    └──────────┬───────────┘
                               │
                       Authentication
                               │
                               ▼
                    ┌──────────────────────┐
                    │    Controllers       │
                    │ Auth / Resource /    │
                    │ Reservation          │
                    └──────────┬───────────┘
                               │
                               ▼
                    ┌──────────────────────┐
                    │      Services        │
                    │ Business Logic       │
                    │ Ownership Checks     │
                    │ Validation           │
                    └──────────┬───────────┘
                               │
                               ▼
                    ┌──────────────────────┐
                    │    Repositories      │
                    │ Spring Data JPA      │
                    └──────────┬───────────┘
                               │
                               ▼
                    ┌──────────────────────┐
                    │ MySQL / PostgreSQL   │
                    │                      │
                    │ users                │
                    │ resources            │
                    │ reservations         │
                    └──────────────────────┘
```

---

# 60. Key Assessment Points

The following points should receive special attention during implementation:

1. **JWT-based authentication**
2. **BCrypt password handling**
3. **Correct ADMIN/USER RBAC**
4. **Stateless Spring Security configuration**
5. **JWT-based reservation ownership**
6. **No `userId` from USER reservation requests**
7. **USER can only retrieve own reservations**
8. **ADMIN can retrieve all reservations**
9. **Resource and reservation CRUD**
10. **Reservation status validation**
11. **BigDecimal for price**
12. **Reservation overlap prevention**
13. **Status/min/max price filtering**
14. **Pagination**
15. **Optional sorting**
16. **Proper validation**
17. **Proper 400/401/403/404/409 responses**
18. **JPA relationships**
19. **Swagger/OpenAPI**
20. **Unit and integration/security tests**
21. **Clear README and setup instructions**

The most important security rule is:

```text
JWT → authenticated user → database user → reservation.owner
```

Never:

```text
Request body → userId → reservation.owner
```

This ensures the booking system prevents unauthorized ownership manipulation and cross-user reservation access.
