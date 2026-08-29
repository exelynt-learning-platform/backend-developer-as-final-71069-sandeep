// done
# backend-developer-as-final-71069-sandeep
Final Project Assignment - This repository contains the complete final project code and documentation.

# Resource Booking System

A Spring Boot REST API for managing resources and reservations.

## 1. Project Overview

This project provides APIs for managing bookable resources and creating reservations for them. It supports JWT authentication and separate USER and ADMIN roles.

## 2. Technology Stack

- Java
- Spring Boot
- Spring Data JPA
- Spring Security
- JWT
- MySQL
- Maven
- Swagger/OpenAPI
- JUnit / Mockito

## 3. Requirements

- Java 17+
- Maven
- MySQL

## 4. Project Structure

The main packages are organized as:

```text
src/main/java
├── config
├── controller
├── dto
├── entity
├── exception
├── repository
├── security
└── service
```

Controllers handle API requests, services contain business logic, repositories handle database operations, and DTOs are used for API request/response data.

## 5. Database Setup

Create a MySQL database:

```sql
CREATE DATABASE booking_db;
```

Update the database username and password in `application.properties` if required.

The application uses JPA/Hibernate to create and update the required tables.

## 6. Environment Variables

The application can be configured using database and JWT environment variables:

```text
DB_URL
DB_USERNAME
DB_PASSWORD
JWT_SECRET
JWT_EXPIRATION
```

Example:

```text
DB_URL=jdbc:mysql://localhost:3306/booking_db
DB_USERNAME=root
DB_PASSWORD=your_password
JWT_SECRET=your_secret
JWT_EXPIRATION=3600000
```

## 7. Application Configuration

The application runs on port `8080` by default.

The main configuration is available in:

```text
src/main/resources/application.properties
```

## 8. How to Run

On Windows:

```bash
mvnw.cmd spring-boot:run
```

On Linux/macOS:

```bash
./mvnw spring-boot:run
```

The application will be available at:

```text
http://localhost:8080
```

## 9. Seed Users

### ADMIN

```text
Email: admin@example.com
Password: Admin@123
Role: ADMIN
```

### USER

```text
Email: user@example.com
Password: User@123
Role: USER
```

Passwords are stored as BCrypt hashes.

## 10. API Documentation

Swagger/OpenAPI is available at:

```text
http://localhost:8080/swagger-ui.html
```

OpenAPI JSON:

```text
http://localhost:8080/v3/api-docs
```

## 11. Authentication

Login using:

```http
POST /api/auth/login
```

Example request:

```json
{
  "email": "user@example.com",
  "password": "User@123"
}
```

The response contains a JWT access token.

For protected APIs, send the token as:

```text
Authorization: Bearer <token>
```

ADMIN and USER roles have different permissions.

## 12. API Examples

### Resources

```http
GET /api/resources
POST /api/resources
PUT /api/resources/{id}
DELETE /api/resources/{id}
```

Example resource:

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

### Reservations

```http
POST /api/reservations
GET /api/reservations
GET /api/reservations/{id}
PUT /api/reservations/{id}
DELETE /api/reservations/{id}
```

Example reservation:

```json
{
  "resourceId": 1,
  "startTime": "2026-08-30T10:00:00",
  "endTime": "2026-08-30T12:00:00"
}
```

## 13. Reservation Rules

- A reservation cannot start in the past.
- End time must be after start time.
- A resource cannot have overlapping active reservations.
- Reservation price is calculated from the resource's hourly price and reservation duration.
- Users can only access their own reservations.
- ADMIN users can manage resources and reservations.
- A resource with active reservations cannot be deleted.
- Cancelled reservations do not block resource deletion.

## 14. Filtering

Reservations can be filtered by status and price.

Example:

```http
GET /api/reservations?status=PENDING&minPrice=400&maxPrice=1000
```

## 15. Pagination

Reservations support pagination.

Example:

```http
GET /api/reservations?page=0&size=10
```

## 16. Sorting

Reservations support sorting.

Example:

```http
GET /api/reservations?sort=price,desc
```

## 17. Testing

Run the automated tests with:

```bash
mvnw.cmd test
```

API testing can also be performed using Postman.

The project also contains API/integration test scripts for checking authentication, authorization, reservations, validation, and resource deletion.

## 18. Error Responses

The API uses standard HTTP status codes for different situations:

```text
200 OK
201 Created
204 No Content
400 Bad Request
401 Unauthorized
403 Forbidden
404 Not Found
409 Conflict
500 Internal Server Error
```

Examples:

- `400` for invalid reservation dates
- `401` when authentication is missing or invalid
- `403` when the user does not have permission
- `404` when a requested resource or reservation does not exist
- `409` when a reservation conflicts with an existing booking
