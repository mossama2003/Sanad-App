// ignore_for_file: non_constant_identifier_names

/// Production
String BASE_URL = 'https://testapi.joinsanad.org/api/';

/// Auth
String SIGN_UP = 'auth/registration/';

String SIGN_IN = 'auth/login/';

String GOOGLE_SIGN_IN = 'oauth2/';

String GET_USER = 'auth/user/';

String REFRESH_TOKEN = 'auth/token/refresh/';

String LOG_OUT = 'auth/logout/';

String CHANGE_PASSWORD = 'auth/password/change/';

String PASSWORD_RESET = 'auth/password/reset/';

String PASSWORD_RESET_CONFIRM = 'auth/password/reset/confirm/';

String UPDATE_ACCOUNT = 'auth/user/';

String UPDATE_PROFILE = 'v1/users/profile/update/';

String DELETE_ACCOUNT = 'v1/users/profile/delete/';

/// Skills
String GET_SKILLS = 'v1/categories/select_category/';

/// SHARED Volunteering and Organization
//EVENTS
String GET_EVENTS = 'v1/events/read_event/';

String EVENT_QR(int ID) => 'v1/events/read_event/$ID/';

String GET_NOTIFICATIONS = 'v1/users/notification_inbox/';

String REGISTER_FCM_DEVICE = '/api/fcm/devices/';

//CASES
String CREATE_CASE = 'v1/cases/manage_case/';

String UPDATE_CASE(int id) => 'v1/cases/manage_case/$id/';

String GET_CASES(bool me) => 'v1/cases/read_case/?me=$me';

String GET_CASE_COMMENTS(int caseId) => 'v1/cases/case_comments/?case=$caseId';

String ADD_CASE_COMMENT = 'v1/cases/case_comments/';

String GET_CASE_CHAT_TOKEN(int caseId) =>
    'v1/cases/read_case/$caseId/chat_token/';

String EDIT_CASE_COMMENT(int id) => 'v1/cases/case_comments/$id/';

String DELETE_CASE_COMMENT(int id) => 'v1/cases/case_comments/$id/';

String DELETE_CASE(int id) => 'v1/cases/manage_case/$id/';

String LIKE_CASE(int id) => 'v1/cases/like/$id/';

//EMERGENCY
String GET_EMERGENCY(bool me) => 'v1/emergency/read_emergency_case/?me=$me';

/// Chat
String GET_CHAT_TOKEN(int eventId) =>
    'v1/events/read_event/$eventId/chat_token/';

String GET_CHAT_HISTORY = 'v1/events/event_chat/';

String SEND_CHAT_MESSAGE = 'v1/events/event_chat/';

String EVENT_MEMBER_BATCH_UPDATE(int eventId) =>
    'v1/events/event_member_batch_update/$eventId/';

String EDIT_MESSAGE(int messageId) => 'v1/events/event_chat/$messageId/';

String DELETE_MESSAGE = 'v1/events/event_chat/batch_delete/';

String EVENT_MEMBERS = 'v1/events/read_event_member/';

String MANAGE_EVENT_MEMBER(int id) => 'v1/events/manage_event_member/$id/';

String LEAVE_EVENT_CHAT = 'v1/events/leave/';

String REPORT_EVENT_CHAT = 'v1/events/event_report/';

String SEARCH_CHAT_MESSAGES = 'v1/events/event_chat/search/';

String SEARCH_CHAT_CONTEXT = 'v1/events/event_chat/search_context/';

/// Volunteering Endpoints
String JOIN_EVENT = 'v1/events/join/';

String LEAVE_EVENT = 'v1/events/leave/';

String SCAN_QR = 'v1/events/scan/';

String VOLUNTEER_HOME = 'v1/dashboard/home/volunteer/';

String VOLUNTEER_COMMUNITIES = 'v1/events/read_event/';

String JOIN_EMERGENCY = 'v1/emergency/join/';

String GET_ALL_BADGES = 'v1/portal/badges/';

String GET_XP_ACTIVITIES(int ID) => 'v1/users/xp_activities/?volunteer=$ID';

String GET_LEADERBOARD = 'v1/dashboard/leaderboard/';

/// Organization Endpoints
String CREATE_ORGANIZATION_EVENT = 'v1/events/manage_event/';

String UPDATE_ORGANIZATION_EVENT(int ID) => 'v1/events/manage_event/$ID/';

String DELETE_ORGANIZATION_EVENT(int ID) => 'v1/events/manage_event/$ID/';

String ORGANIZATION_HOME = 'v1/dashboard/home/organization/';

String CREATE_EMERGENCY = 'v1/emergency/manage_emergency_case/';

String DELETE_EMERGENCY(int ID) => 'v1/emergency/manage_emergency_case/$ID/';

String UPDATE_EMERGENCY(int id) => 'v1/emergency/manage_emergency_case/$id/';

/// Support
String FAQS = 'v1/portal/faq/';

String CONTACT_US = 'v1/portal/contact_us/';

String TERMS_CONDITIONS = 'v1/portal/terms/';
