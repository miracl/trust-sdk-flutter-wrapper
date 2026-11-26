import 'package:pigeon/pigeon.dart';

class MConfiguration {
  final String projectId;
  final String? projectUrl;
  final String applicationInfo;

  MConfiguration(
    this.projectId,
    this.projectUrl,
    this.applicationInfo,
  );
}

class MActivationTokenResponse {
  final String projectId;
  final String? accessId;
  final String userId;
  final String activationToken;

  MActivationTokenResponse(
    this.projectId,
    this.accessId,
    this.userId,
    this.activationToken,
  );
}

enum MVerificationMethod {
   fullCustom, 
   standardEmail
}

enum MEmailVerificationMethod {
  code,
  link
}

enum MIdentityType {
  email, 
  alphanumeric
}

class MCrossDeviceSession {
  final String sessionId;
  final String sessionDescription;
  final String userId;
  final String projectId;
  final String signingHash;

  MCrossDeviceSession(
    this.sessionId,
    this.sessionDescription,
    this.userId,
    this.projectId,
    this.signingHash
  );
}

class MAuthenticationSessionDetails {
  final String userId;
  final String projectName;
  final String projectLogoURL;
  final String projectId; 
  final int pinLength;
  final MVerificationMethod verificationMethod;
  final String verificationURL;
  final String verificationCustomText;
  final String identityTypeLabel;
  final bool quickCodeEnabled;
  final MIdentityType identityType;
  final String accessId;

  MAuthenticationSessionDetails(
    this.userId, 
    this.projectName,
    this.projectLogoURL,
    this.projectId,
    this.pinLength,
    this.verificationMethod,
    this.verificationURL,
    this.verificationCustomText,
    this.identityTypeLabel,
    this.quickCodeEnabled,
    this.identityType,
    this.accessId
  );
}

class MUser {
  final String projectId;
  final bool revoked;
  final String userId;
  final int pinLength;
  final String hashedMpinId;

  MUser(
    this.projectId,
    this.revoked,
    this.userId,
    this.pinLength,
    this.hashedMpinId,
  );
}

class MQuickCode {
  final String code;
  final int expiryTime;
  final int ttlSeconds;

  MQuickCode(this.code, this.expiryTime, this.ttlSeconds);
}

class MSignature {
  final String u;
  final String v;
  final String dtas;
  final String mpinId;
  final String hash;
  final String publicKey;

  MSignature(this.u, this.v, this.dtas, this.mpinId, this.hash, this.publicKey);
}

class MSigningResult {
  final MSignature signature;
  final int timestamp;

  MSigningResult(this.signature, this.timestamp);
}

class MActivationTokenErrorResponse {
  final String projectId;
  final String? accessId;
  final String userId;

  MActivationTokenErrorResponse(this.projectId, this.accessId, this.userId);
}

class MEmailVerificationResponse {
  final int backoff;
  final MEmailVerificationMethod emailVerificationMethod;

  MEmailVerificationResponse(this.backoff, this.emailVerificationMethod);
}

enum MConfigurationExceptionCode {
  emptyProjectId,
  invalidProjectUrl;
}

enum MEmailVerificationExceptionCode {
  emptyUserId,
  invalidSessionDetails,
  requestBackoff,
  verificaitonFail;
}

enum MActivationTokenExceptionCode {
  emptyUserId,
  emptyVerificationCode,
  unsuccessfulVerification,
  getActivationTokenFail;
}

enum MRegistrationExceptionCode {
  emptyUserId,
  emptyActivationToken,
  invalidActivationToken,
  registrationFail,
  unsupportedEllipticCurve,
  pinCancelled,
  invalidPin,
  projectMismatch;
}

enum MAuthenticationExceptionCode {
  invalidUserData,
  invalidQRCode,
  invalidPushNotificationPayload,
  userNotFound,
  invalidLink,
  authenticationFail,
  revoked,
  invalidAuthenticationSession,
  unsuccessfulAuthentication,
  pinCancelled,
  invalidPin, 
  invalidCrossDeviceSession;
}

enum MQuickCodeExceptionCode {
  revoked,
  unsuccessfulAuthentication,
  pinCancelled,
  invalidPin,
  generationFail;
}

enum MCrossDeviceSessionExceptionCode {
  invalidLink,
  invalidQRCode,
  invalidNotificationPayload,
  invalidCrossDeviceSession,
  getCrossDeviceSessionFail,
  abortCrossDeviceSessionFail;
}

enum MAuthenticationSessionDetailsExceptionCode {
  invalidLink,
  invalidQRCode,
  invalidNotificationPayload,
  invalidAuthenticationSessionDetails,
  getAuthenticationSessionDetailsFail,
  abortSessionFail;
}

enum MSigningExceptionCode {
  emptyMessageHash,
  emptyPublicKey,
  invalidUserData,
  pinCancelled,
  invalidPin,
  signingFail,
  revoked,
  unsuccessfulAuthentication,
  invalidSigningSession,
  invalidSigningSessionDetails;
}

@HostApi()
abstract class MiraclSdk {
  @asyncCallback
  void initSdk(MConfiguration configuration);

  @asyncCallback
  void updateProjectSettings(String projectId, String projectUrl);

  @asyncCallback
  void setProjectId(String projectId);

  @asyncCallback
  MEmailVerificationResponse sendVerificationEmail(
    String userId,
    MCrossDeviceSession? crossDeviceSession
  );

  @asyncCallback
  MActivationTokenResponse getActivationTokenByURI(String uri);

  @asyncCallback
  MActivationTokenResponse getActivationTokenByUserIdAndCode(String userId, String code);

  @asyncCallback
  List<MUser> getUsers();

  @asyncCallback
  MUser register(
    String userId,
    String activationToken,
    String pin,
    String? pushToken,
  );

  @asyncCallback
  String authenticate(
    MUser user,
    String pin,
  );

  @asyncCallback
  void delete(MUser user);

  @asyncCallback
  MUser? getUser(String userId);

  @asyncCallback
  MQuickCode generateQuickCode(MUser user, String pin);

  @asyncCallback
  MSigningResult sign(MUser user, Uint8List message, String pin);

  @asyncCallback
  bool authenticateWithQrCode(MUser user, String qrCode, String pin);

  @asyncCallback
  bool authenticateWithLink(MUser user, String link, String pin);

  @asyncCallback
  bool authenticateWithNotificationPayload(
    Map<String, String> payload,
    String pin,
  );

  @asyncCallback
  MAuthenticationSessionDetails getAuthenticationSessionDetailsFromQRCode(
    String qrCode
  );

  @asyncCallback
  MAuthenticationSessionDetails getAuthenticationSessionDetailsFromLink(
    String link
  );

  @asyncCallback
  MAuthenticationSessionDetails getAuthenticationSessionDetailsFromPushNofitifactionPayload(
    Map<String, String> payload
  );

  @asyncCallback
  MCrossDeviceSession getCrossDeviceSessionFromQRCode(String qrCode);

  @asyncCallback
  MCrossDeviceSession getCrossDeviceSessionFromLink(String link);

  @asyncCallback
  MCrossDeviceSession getCrossDeviceSessionFromPushNotificationPayload(
    Map<String, String> payload
  );

  @asyncCallback
  void authenticateCrossDeviceSession(
    MCrossDeviceSession crossDeviceSession,
    MUser user,
    String pin
  );

  @asyncCallback
  void signCrossDeviceSession(
    MCrossDeviceSession crossDeviceSession,
    MUser user,
    String pin
  );

  @asyncCallback
  void abortCrossDeviceSession(MCrossDeviceSession crossDeviceSession);
}

@FlutterApi()
abstract class MLogger {
  @asyncCallback
  void debug(String category, String message);
  
  @asyncCallback
  void info(String category, String message);
  
  @asyncCallback
  void warning(String category, String message);
  
  @asyncCallback
  void error(String category, String message);
}