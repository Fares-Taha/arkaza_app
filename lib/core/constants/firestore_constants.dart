class FirestoreConstants {
  // Users
  static const String userId = 'id';
  static const String userName = 'name';
  static const String userEmail = 'email';
  static const String userPhone = 'phone';
  static const String userRole = 'role';
  static const String userImage = 'image';
  static const String userCreatedAt = 'createdAt';

  // Properties
  static const String propertyId = 'id';
  static const String propertyTitle = 'title';
  static const String propertyDescription = 'description';
  static const String propertyPrice = 'price';
  static const String propertyLocation = 'location';
  static const String propertyLatitude = 'latitude';
  static const String propertyLongitude = 'longitude';
  static const String propertyImages = 'images';
  static const String propertyBedrooms = 'bedrooms';
  static const String propertyBathrooms = 'bathrooms';
  static const String propertyArea = 'area';
  static const String propertyFloor = 'floor';
  static const String propertyStatus = 'status';
  static const String propertyCreatedAt = 'createdAt';

  // Customers
  static const String customerId = 'id';
  static const String customerName = 'name';
  static const String customerPhone = 'phone';
  static const String customerPropertyId = 'propertyId';
  static const String customerSalesId = 'salesId';
  static const String customerVisitDate = 'visitDate';
  static const String customerVisitTime = 'visitTime';
  static const String customerStatus = 'status';
  static const String customerNotes = 'notes';
  static const String customerCreatedAt = 'createdAt';

  // Daily Reports
  static const String reportId = 'id';
  static const String reportSalesId = 'salesId';
  static const String reportDate = 'date';
  static const String reportCalls = 'calls';
  static const String reportActiveCalls = 'activeCalls';
  static const String reportRequests = 'requests';
  static const String reportMeetings = 'meetings';
  static const String reportVisits = 'visits';
  static const String reportAds = 'ads';
  static const String reportNotes = 'notes';
  static const String reportCreatedAt = 'createdAt';

  // Attendance
  static const String attendanceId = 'id';
  static const String attendanceEmployeeId = 'employeeId';
  static const String attendanceArrivalTime = 'arrivalTime';
  static const String attendanceLeaveTime = 'leaveTime';
  static const String attendanceStatus = 'status';
  static const String attendanceLocation = 'location';
  static const String attendanceDate = 'date';

  // Leaves
  static const String leaveId = 'id';
  static const String leaveEmployeeId = 'employeeId';
  static const String leaveType = 'type';
  static const String leaveReason = 'reason';
  static const String leaveStatus = 'status';
  static const String leaveStartDate = 'startDate';
  static const String leaveEndDate = 'endDate';

  // Meetings
  static const String meetingId = 'id';
  static const String meetingPropertyId = 'propertyId';
  static const String meetingCustomerId = 'customerId';
  static const String meetingSalesId = 'salesId';
  static const String meetingDate = 'date';
  static const String meetingTime = 'time';
  static const String meetingNotes = 'notes';
  static const String meetingStatus = 'status';
  static const String meetingCreatedAt = 'createdAt';
}
