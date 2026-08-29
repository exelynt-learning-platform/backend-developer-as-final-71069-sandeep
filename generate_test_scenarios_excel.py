import openpyxl
from openpyxl.styles import Font, Alignment, PatternFill, Border, Side
from openpyxl.utils import get_column_letter

def create_styled_excel():
    # Initialize workbook
    wb = openpyxl.Workbook()
    
    # ---------------------------------------------------------
    # STYLES DEFINITION
    # ---------------------------------------------------------
    # Colors
    header_fill = PatternFill(start_color="1F497D", end_color="1F497D", fill_type="solid")  # Navy Blue
    zebra_fill = PatternFill(start_color="F2F5F8", end_color="F2F5F8", fill_type="solid")   # Very light blue-gray
    white_fill = PatternFill(start_color="FFFFFF", end_color="FFFFFF", fill_type="solid")
    pass_fill = PatternFill(start_color="E2EFDA", end_color="E2EFDA", fill_type="solid")    # Soft green
    
    # Fonts
    title_font = Font(name="Segoe UI", size=16, bold=True, color="FFFFFF")
    header_font = Font(name="Segoe UI", size=11, bold=True, color="FFFFFF")
    data_font = Font(name="Segoe UI", size=10, bold=False, color="000000")
    bold_data_font = Font(name="Segoe UI", size=10, bold=True, color="000000")
    pass_font = Font(name="Segoe UI", size=10, bold=True, color="375623")
    
    # Alignments
    center_align = Alignment(horizontal="center", vertical="center", wrap_text=True)
    left_align = Alignment(horizontal="left", vertical="center", wrap_text=True)
    right_align = Alignment(horizontal="right", vertical="center", wrap_text=True)
    
    # Borders
    thin_border = Border(
        left=Side(style='thin', color='D9D9D9'),
        right=Side(style='thin', color='D9D9D9'),
        top=Side(style='thin', color='D9D9D9'),
        bottom=Side(style='thin', color='D9D9D9')
    )
    double_bottom_border = Border(
        left=Side(style='thin', color='D9D9D9'),
        right=Side(style='thin', color='D9D9D9'),
        top=Side(style='thin', color='D9D9D9'),
        bottom=Side(style='double', color='000000')
    )

    # =========================================================
    # SHEET 1: API Test Cases & Scenarios
    # =========================================================
    ws1 = wb.active
    ws1.title = "API Test Cases"
    ws1.views.sheetView[0].showGridLines = True
    
    # Title Row
    ws1.merge_cells("A1:K1")
    title_cell = ws1["A1"]
    title_cell.value = "Resource Booking System - API Test Cases & Scenarios"
    title_cell.font = title_font
    title_cell.fill = header_fill
    title_cell.alignment = center_align
    ws1.row_dimensions[1].height = 40
    
    # Headers
    headers1 = [
        "Scenario ID", "Module", "Method", "API Endpoint", 
        "Test Case Description", "Role Required", "Request Payload (JSON)", 
        "Expected Status", "Expected Response Body / Message", "Actual Status", "Test Result"
    ]
    
    for col_idx, header in enumerate(headers1, 1):
        cell = ws1.cell(row=2, column=col_idx, value=header)
        cell.font = header_font
        cell.fill = header_fill
        cell.alignment = center_align
        cell.border = thin_border
    ws1.row_dimensions[2].height = 28
    
    # Data Rows
    test_cases = [
        (
            "TC_AUTH_01", "Authentication", "POST", "/api/auth/login",
            "Successful authentication with valid Admin credentials", "None (Anonymous)",
            '{\n  "email": "admin@example.com",\n  "password": "Admin@123"\n}',
            "200 OK", "JSON response containing token details: 'accessToken', 'tokenType'='Bearer', 'email', 'role'='ADMIN', and 'expiresIn'.",
            "200 OK", "PASSED"
        ),
        (
            "TC_AUTH_02", "Authentication", "POST", "/api/auth/login",
            "Successful authentication with valid User credentials", "None (Anonymous)",
            '{\n  "email": "user@example.com",\n  "password": "User@123"\n}',
            "200 OK", "JSON response containing token details: 'accessToken', 'tokenType'='Bearer', 'email', 'role'='USER', and 'expiresIn'.",
            "200 OK", "PASSED"
        ),
        (
            "TC_AUTH_03", "Authentication", "POST", "/api/auth/login",
            "Login fails with invalid password", "None (Anonymous)",
            '{\n  "email": "user@example.com",\n  "password": "WrongPassword"\n}',
            "401 Unauthorized", "Error message detail: 'Bad credentials' or 'Unauthorized'.",
            "401 Unauthorized", "PASSED"
        ),
        (
            "TC_RES_01", "Resource", "GET", "/api/resources",
            "Enforce token authentication for viewing resources", "None (Anonymous)",
            "Empty",
            "401 Unauthorized", "JSON payload with error message containing 'Full authentication is required'.",
            "401 Unauthorized", "PASSED"
        ),
        (
            "TC_RES_02", "Resource", "POST", "/api/resources",
            "Create resource - Restricted to ADMIN role only (USER attempts)", "USER",
            '{\n  "name": "Hack Room",\n  "type": "ROOM",\n  "price": 200.00,\n  "available": true\n}',
            "403 Forbidden", "JSON error mapping with status 403 Forbidden.",
            "403 Forbidden", "PASSED"
        ),
        (
            "TC_RES_03", "Resource", "POST", "/api/resources",
            "Successful resource creation by ADMIN", "ADMIN",
            '{\n  "name": "Executive Boardroom",\n  "description": "Premium conference room",\n  "type": "ROOM",\n  "location": "Pune",\n  "price": 800.00,\n  "available": true\n}',
            "201 Created", "Returns created Resource details (id, name, description, price, available=true).",
            "201 Created", "PASSED"
        ),
        (
            "TC_RES_04", "Resource", "GET", "/api/resources",
            "Get list of all resources (Accessible to both USER and ADMIN)", "USER / ADMIN",
            "Empty",
            "200 OK", "JSON array representing the list of seeded and created resources.",
            "200 OK", "PASSED"
        ),
        (
            "TC_RESERV_01", "Reservation", "POST", "/api/reservations",
            "Successful reservation creation & price calculation (rate * hours)", "USER / ADMIN",
            '{\n  "resourceId": <Resource_ID>,\n  "startTime": "2026-08-29T10:00:00",\n  "endTime": "2026-08-29T12:00:00"\n}',
            "201 Created", "Returns reservation with status PENDING and price = price_rate * 2 hours.",
            "201 Created", "PASSED"
        ),
        (
            "TC_RESERV_02", "Reservation", "POST", "/api/reservations",
            "Validation failure: Reservation start time is set in the past", "USER / ADMIN",
            '{\n  "resourceId": <Resource_ID>,\n  "startTime": "2020-01-01T10:00:00",\n  "endTime": "2020-01-01T12:00:00"\n}',
            "400 Bad Request", "JSON error mapping containing 'Start time must be in the future'.",
            "400 Bad Request", "PASSED"
        ),
        (
            "TC_RESERV_03", "Reservation", "POST", "/api/reservations",
            "Validation failure: End time is before/equal to start time", "USER / ADMIN",
            '{\n  "resourceId": <Resource_ID>,\n  "startTime": "2026-08-29T12:00:00",\n  "endTime": "2026-08-29T10:00:00"\n}',
            "400 Bad Request", "JSON error mapping containing 'End time must be after start time'.",
            "400 Bad Request", "PASSED"
        ),
        (
            "TC_RESERV_04", "Reservation", "POST", "/api/reservations",
            "Conflict check: Attempting to reserve an already booked slot (Overlap)", "USER / ADMIN",
            '{\n  "resourceId": <Resource_ID>,\n  "startTime": "2026-08-29T10:30:00",\n  "endTime": "2026-08-29T11:30:00"\n}',
            "409 Conflict", "Error details with code 'RESOURCE_ALREADY_BOOKED' and overlap message.",
            "409 Conflict", "PASSED"
        ),
        (
            "TC_RESERV_05", "Reservation", "GET", "/api/reservations",
            "Query user's own reservations with pagination, sorting, & status filters", "USER / ADMIN",
            "Empty",
            "200 OK", "JSON Page object containing filtered reservations (e.g., status=PENDING, sort=price,desc).",
            "200 OK", "PASSED"
        ),
        (
            "TC_RESERV_06", "Reservation", "GET", "/api/reservations/<ID>",
            "Enforce security context ownership (User B tries to view User A's booking)", "USER (User B)",
            "Empty",
            "403 Forbidden", "JSON error mapping indicating Forbidden access.",
            "403 Forbidden", "PASSED"
        ),
        (
            "TC_RESERV_07", "Reservation", "PUT", "/api/reservations/<ID>",
            "Confirm/Cancel reservation (Restricted to ADMIN role only)", "ADMIN",
            '{\n  "status": "CONFIRMED"\n}',
            "200 OK", "Returns updated reservation details with status set to CONFIRMED.",
            "200 OK", "PASSED"
        ),
        (
            "TC_RES_05", "Resource", "DELETE", "/api/resources/<ID>",
            "Enforce deletion protection: Deny deleting resource with active bookings", "ADMIN",
            "Empty",
            "409 Conflict", "Error message code 'RESOURCE_HAS_ACTIVE_RESERVATIONS'.",
            "409 Conflict", "PASSED"
        ),
        (
            "TC_RES_06", "Resource", "DELETE", "/api/resources/<ID>",
            "Successful deletion of resource once all bookings are CANCELLED", "ADMIN",
            "Empty",
            "204 No Content", "No response body; database record and associated cancelled reservations removed.",
            "204 No Content", "PASSED"
        )
    ]
    
    for row_idx, tc in enumerate(test_cases, 3):
        fill = zebra_fill if row_idx % 2 == 0 else white_fill
        for col_idx, val in enumerate(tc, 1):
            cell = ws1.cell(row=row_idx, column=col_idx, value=val)
            cell.font = data_font
            cell.border = thin_border
            cell.fill = fill
            
            # Alignments & Formatting
            if col_idx in [1, 2, 3, 6, 8, 10]:
                cell.alignment = center_align
            elif col_idx == 11:  # Test Result (PASSED)
                cell.alignment = center_align
                cell.font = pass_font
                cell.fill = pass_fill
            else:
                cell.alignment = left_align
        ws1.row_dimensions[row_idx].height = 65

    # =========================================================
    # SHEET 2: Database Constraints
    # =========================================================
    ws2 = wb.create_sheet(title="Database Constraints")
    ws2.views.sheetView[0].showGridLines = True
    
    # Title Row
    ws2.merge_cells("A1:E1")
    title_cell2 = ws2["A1"]
    title_cell2.value = "Resource Booking System - Database Constraints & Schemas"
    title_cell2.font = title_font
    title_cell2.fill = header_fill
    title_cell2.alignment = center_align
    ws2.row_dimensions[1].height = 40
    
    headers2 = ["Table Name", "Column Name / Index", "Constraint / Index Type", "Description / Business Rule", "DB Behavior"]
    for col_idx, header in enumerate(headers2, 1):
        cell = ws2.cell(row=2, column=col_idx, value=header)
        cell.font = header_font
        cell.fill = header_fill
        cell.alignment = center_align
        cell.border = thin_border
    ws2.row_dimensions[2].height = 28
    
    db_constraints = [
        ("users", "email", "UNIQUE INDEX", "Ensures no two user accounts can be registered under the same email address.", "Fails insert/update with Duplicate Key exception."),
        ("resources", "price", "Decimal (12,2)", "Enforces currency integrity with high-precision rate mapping. Required.", "Stored as DECIMAL type in MySQL, avoiding floating point precision errors."),
        ("reservations", "resource_id", "FOREIGN KEY (Cascade Delete)", "Relates reservations to target resources. Cleans up associated reservations upon resource removal.", "Deletes all cancelled/child bookings from database if the parent resource is deleted."),
        ("reservations", "user_id", "FOREIGN KEY", "Associates booking record with the owning user.", "Restricts user records from being deleted if active reservations exist."),
        ("reservations", "idx_reservation_user", "INDEX", "Optimizes reservation search and lookup queries by User ID.", "Speeds up pagination and filter queries by owner context."),
        ("reservations", "idx_reservation_start_time, idx_reservation_end_time", "INDEX", "Optimizes index range scans for overlapping time queries.", "Enables fast validation checks during reservation creation.")
    ]
    
    for row_idx, dc in enumerate(db_constraints, 3):
        fill = zebra_fill if row_idx % 2 == 0 else white_fill
        for col_idx, val in enumerate(dc, 1):
            cell = ws2.cell(row=row_idx, column=col_idx, value=val)
            cell.font = data_font
            cell.border = thin_border
            cell.fill = fill
            if col_idx in [1, 2, 3]:
                cell.alignment = center_align
            else:
                cell.alignment = left_align
        ws2.row_dimensions[row_idx].height = 45

    # =========================================================
    # SHEET 3: Business Rules
    # =========================================================
    ws3 = wb.create_sheet(title="Business Rules")
    ws3.views.sheetView[0].showGridLines = True
    
    # Title Row
    ws3.merge_cells("A1:D1")
    title_cell3 = ws3["A1"]
    title_cell3.value = "Resource Booking System - Core Business Rules"
    title_cell3.font = title_font
    title_cell3.fill = header_fill
    title_cell3.alignment = center_align
    ws3.row_dimensions[1].height = 40
    
    headers3 = ["Category", "Business Rule / Constraint", "Implementation Strategy", "Exception Details"]
    for col_idx, header in enumerate(headers3, 1):
        cell = ws3.cell(row=2, column=col_idx, value=header)
        cell.font = header_font
        cell.fill = header_fill
        cell.alignment = center_align
        cell.border = thin_border
    ws3.row_dimensions[2].height = 28
    
    business_rules = [
        (
            "Pricing Calculation",
            "Reservation price must be dynamically calculated based on the resource's hourly rate and the exact duration of the reservation.",
            "Calculated in ReservationService using BigDecimal: hours = (duration in minutes) / 60. Price = rate * hours (rounded to 2 decimal places).",
            "N/A"
        ),
        (
            "Double-Booking Prevention",
            "A resource cannot be booked for overlapping time periods. Overlaps are checked at the database level during creation.",
            "ReservationRepository uses a custom JPQL query to check if any non-cancelled reservation exists with start_time < requested_end AND end_time > requested_start.",
            "Throws 409 Conflict with code 'RESOURCE_ALREADY_BOOKED' and message: 'Resource is already booked for the requested time.'"
        ),
        (
            "Resource Deletion Safety",
            "Admin can delete a resource only if there are no active (PENDING or CONFIRMED) bookings. Cancelled bookings do not block deletion.",
            "ResourceService queries for active reservations. If found, deletes are blocked. Otherwise, cascading delete cleans up cancelled child entries.",
            "Throws 409 Conflict with code 'RESOURCE_HAS_ACTIVE_RESERVATIONS' and message: 'Cannot delete resource with active reservations.'"
        ),
        (
            "Ownership Integrity",
            "Users must only be allowed to view or manage their own reservations. Admins can view or manage all bookings.",
            "Controllers extract the currently authenticated user's details via @AuthenticationPrincipal and compare it with the reservation owner context.",
            "Throws 403 Forbidden with custom error details when a USER attempts to access another user's reservation ID."
        ),
        (
            "Date-Time Logic",
            "Reservation bookings cannot start in the past, and the end time must be chronologically after the start time.",
            "Validations added directly to ReservationRequest DTO, checked via @Valid in Controller, and re-verified in ReservationService.",
            "Throws 400 Bad Request with field validation error mappings (e.g. 'Start time must be in the future')."
        )
    ]
    
    for row_idx, br in enumerate(business_rules, 3):
        fill = zebra_fill if row_idx % 2 == 0 else white_fill
        for col_idx, val in enumerate(br, 1):
            cell = ws3.cell(row=row_idx, column=col_idx, value=val)
            cell.font = data_font
            cell.border = thin_border
            cell.fill = fill
            if col_idx == 1:
                cell.alignment = center_align
                cell.font = bold_data_font
            else:
                cell.alignment = left_align
        ws3.row_dimensions[row_idx].height = 65

    # ---------------------------------------------------------
    # Auto-adjust column widths across all sheets
    # ---------------------------------------------------------
    for ws in [ws1, ws2, ws3]:
        for col in ws.columns:
            max_len = 0
            col_letter = get_column_letter(col[0].column)
            for cell in col:
                if cell.row == 1:  # Skip title row in calculating widths
                    continue
                if cell.value:
                    val_str = str(cell.value)
                    # Handle newlines in cells for width estimation
                    lines = val_str.split('\n')
                    for line in lines:
                        if len(line) > max_len:
                            max_len = len(line)
            # Add padding
            ws.column_dimensions[col_letter].width = min(max(max_len + 4, 12), 40)

    # Save to file
    filename = "Resource_Booking_System_Test_Scenarios.xlsx"
    wb.save(filename)
    print(f"Excel file successfully generated and saved as '{filename}'!")

if __name__ == "__main__":
    create_styled_excel()
