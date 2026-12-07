import MIRACLTrust
import Flutter

public class SdkHandler: NSObject, MiraclSdk {
    var mLogger: MLogger
    
    init(mLogger: MLogger){
        self.mLogger = mLogger
    }
    
    func initSdk(configuration: MConfiguration) async throws {
        let flutterLogger = FlutterLogger(
            mLogger: mLogger
        )
        
        do {
            var configurationBuilder: Configuration.Builder
            if let projectURL = configuration.projectUrl {
                configurationBuilder = try Configuration
                    .Builder(
                        projectId: configuration.projectId,
                        projectURL: projectURL
                    )
            } else {
                configurationBuilder = try Configuration
                    .Builder(
                        projectId: configuration.projectId
                    )
            }
            
            configurationBuilder
                .applicationInfo(applicationInfo: configuration.applicationInfo)
                .logger(logger: flutterLogger)
            
            let configuration = try configurationBuilder.build()
            try MIRACLTrust.configure(with: configuration) 
        } catch {
            var details = [String: Any]()
            if let configurationError = error as? ConfigurationError {
                details["exceptionCode"] = configurationError.flutterExceptionCodeRepresentation
            }

            throw createPigeonError(error: error, details: details) 
        }
    }
    
    func updateProjectSettings(projectId: String, projectUrl: String) async throws {
        do {
            try MIRACLTrust.getInstance().updateProjectSettings(
                projectId: projectId,
                projectURL: projectUrl
            )
      } catch {
          var details = [String: Any]()
          if let configurationError = error as? ConfigurationError {
            details["exceptionCode"] = configurationError.flutterExceptionCodeRepresentation
          }
          
          throw createPigeonError(error: error, details: details)
      }
    }
    func setProjectId(projectId: String) async throws {
        do {
            try MIRACLTrust.getInstance().setProjectId(projectId: projectId)
        } catch {
            var details = [String: Any]()
            if let configurationError = error as? ConfigurationError {
                details["exceptionCode"] = configurationError.flutterExceptionCodeRepresentation
            }
            throw createPigeonError(error: error, details: details)
        }
    }
    
    func sendVerificationEmail(
        userId: String,
        crossDeviceSession: MCrossDeviceSession?
    ) async throws -> MEmailVerificationResponse {
        do {
            var response: VerificationResponse

            let miraclTrust = MIRACLTrust.getInstance()
            if let session = crossDeviceSession?.toCrossDeviceSession() {
                response = try await miraclTrust.sendVerificationEmail(
                    userId: userId,
                    crossDeviceSession: session
                )
            } else {
                response = try await miraclTrust.sendVerificationEmail(userId: userId)
            }
            return MEmailVerificationResponse(
                backoff: Int64(response.backoff),
                emailVerificationMethod: MEmailVerificationMethod(rawValue: response.method.rawValue) ?? .link
            )
        } catch {
            var details = [String: Any]()
            
            if let verificationError = error as? VerificationError {
                details["exceptionCode"] = verificationError.flutterExceptionCodeRepresentation
            }
            
            if case let VerificationError.verificaitonFail(verificationError)
                = error, let verificationError {
                details["error"] = verificationError.errorDebugDescription
            }
            
            if case let VerificationError.requestBackoff(backoff) = error {
                details["backoff"] = backoff
            }
            
            let pigeonError = createPigeonError(error: error, details: details)
            throw pigeonError
        }
    }
    
    
    func getActivationTokenByURI(uri: String) async throws -> MActivationTokenResponse {
        do {
            let verificationURL = URL(string: uri)!
            let activationTokenResponse = try await MIRACLTrust.getInstance()
                .getActivationToken(verificationURL: verificationURL)

            let mActTokenResponse = MActivationTokenResponse(
                projectId: activationTokenResponse.projectId, 
                userId: activationTokenResponse.userId, 
                activationToken: activationTokenResponse.activationToken
            )
            return mActTokenResponse
        } catch {
            var details = [String: Any]()

            if let activationTokenError = error as? ActivationTokenError {
                details["exceptionCode"] = activationTokenError.flutterExceptionCodeRepresentation
            }
            
            if let activationTokenError = error as? ActivationTokenError {
                if case let ActivationTokenError.unsuccessfulVerification(activationTokenErrorResponse: response) 
                    = activationTokenError, let response {
                    let mActivationTokenErrorResponse = MActivationTokenErrorResponse(
                        projectId: response.projectId,
                        accessId: response.accessId,
                        userId: response.userId
                    )

                    details["activationTokenErrorResponse"] = mActivationTokenErrorResponse
                }
            }

            if case let ActivationTokenError.getActivationTokenFail(activationTokenError) = error, let activationTokenError { 
                details["error"] = activationTokenError.errorDebugDescription       
            }

            let pigeonError = createPigeonError(error: error, details: details)
            throw pigeonError
        }
    }
    func getActivationTokenByUserIdAndCode(userId: String, code: String) async throws -> MActivationTokenResponse {
        do {
            let activationTokenResponse = try await MIRACLTrust.getInstance()
                .getActivationToken(userId: userId, code: code)
            let mActTokenResponse = MActivationTokenResponse(
                projectId: activationTokenResponse.projectId , 
                userId: activationTokenResponse.userId, 
                activationToken: activationTokenResponse.activationToken
            )
            return mActTokenResponse
        } catch {
            var details = [String: Any]()

            if let activationTokenError = error as? ActivationTokenError {
                details["exceptionCode"] = activationTokenError.flutterExceptionCodeRepresentation
            }
            
            if let activationTokenError = error as? ActivationTokenError {
                if case let ActivationTokenError.unsuccessfulVerification(activationTokenErrorResponse: response) 
                    = activationTokenError, let response {
                    let mActivationTokenErrorResponse = MActivationTokenErrorResponse(
                        projectId: response.projectId,
                        accessId: response.accessId,
                        userId: response.userId
                    )

                    details["activationTokenErrorResponse"] = mActivationTokenErrorResponse
                }
            }

            if case let ActivationTokenError.getActivationTokenFail(activationTokenError) = error, let activationTokenError { 
                details["error"] = activationTokenError.errorDebugDescription       
            }

            let pigeonError = self.createPigeonError(error: error, details: details)
            throw pigeonError
        }
    }

    func getUsers() async throws -> [MUser] {
        do {
            return try await MIRACLTrust.getInstance().getUsers().map({ user in
                user.toMUser()
            })
        } catch {
            throw self.createPigeonError(error: error)
        }
    }
    func register(userId: String, activationToken: String, pin: String, pushToken: String?) async throws -> MUser {
        do {
            let mUser = try await MIRACLTrust.getInstance().register(
                userId: userId, 
                activationToken: activationToken, 
                didRequestPinHandler: { processPinHandler  in 
                    processPinHandler(pin)
                }
            ).toMUser()
            
            return mUser
        } catch {
            var details = [String: Any]()
              
            if let registrationError = error as? RegistrationError {
              details["exceptionCode"] = registrationError.flutterExceptionCodeRepresentation
            }

            if case let RegistrationError.registrationFail(registrationError) = error, let registrationError { 
              details["error"] = registrationError.errorDebugDescription       
            }
            
            let pigeonError = self.createPigeonError(error: error, details: details)
            throw pigeonError
        }
    }
    func authenticate(user: MUser, pin: String) async throws -> String {
        do {
            let miraclTrust = MIRACLTrust.getInstance()
            let user = try await getUserOrThrow(userId: user.userId)
            let jwt = try await miraclTrust.authenticate(
                user: user, 
                didRequestPinHandler: { processPinHandler in 
                    processPinHandler(pin)
                }
            )
            return jwt
        } catch {
            var details = [String: Any]()

            if let authError = error as? AuthenticationError {
                details["exceptionCode"] = authError.flutterExceptionCodeRepresentation
            }

            if case let AuthenticationError.authenticationFail(authenticationError) = error, let authenticationError { 
                details["error"] = authenticationError.errorDebugDescription       
            }
            
            let pigeonError = self.createPigeonError(error: error, details: details)
            throw pigeonError
        }
    }
    func delete(user: MUser) async throws {
        let user = try await getUserOrThrow(userId: user.userId)
        do {
            try await MIRACLTrust.getInstance().delete(user: user)
        } catch {
            throw createPigeonError(error: error)
        }
    }
    
    func getUser(userId: String) async throws -> MUser? {
        do {
            let user = try await MIRACLTrust.getInstance().getUser(userId: userId)
            return user?.toMUser()
        } catch {
            throw createPigeonError(error: error)
        }
    }
    func generateQuickCode(user: MUser, pin: String) async throws -> MQuickCode {
        do {
            let miraclTrust = MIRACLTrust.getInstance()
            guard let sdkUser = try await miraclTrust.getUser(userId: user.userId) else {
                throw QuickCodeError.generationFail(nil)
            }
            let quickCode = try await miraclTrust.generateQuickCode(
                user: sdkUser, 
                didRequestPinHandler: { processPinHandler in
                    processPinHandler(pin)
                }
            )
            let mquickCode = MQuickCode(
                code: quickCode.code,
                expiryTime: Int64(quickCode.expireTime.timeIntervalSince1970),
                ttlSeconds: Int64(quickCode.ttlSeconds)
            )
            return mquickCode
        } catch {
            var details = [String: Any]()
            
            if let quickCodeError = error as? QuickCodeError {
                details["exceptionCode"] = quickCodeError.flutterExceptionCodeRepresentation
            }

            if case let QuickCodeError.generationFail(quickCodeError) = error, let quickCodeError { 
                details["error"] = quickCodeError.errorDebugDescription       
            }
            
            let pigeonError = self.createPigeonError(error: error, details: details)
            throw pigeonError
        }
    }
    func sign(user: MUser, message: FlutterStandardTypedData, pin: String) async throws -> MSigningResult {
        let user = try await getUserOrThrow(userId: user.userId)
        do {
            let signingResult = try await MIRACLTrust.getInstance().sign(
                message: message.data, 
                user: user, 
                didRequestSigningPinHandler: { processPinHandler in 
                    processPinHandler(pin)
                })
            
            return MSigningResult(
                signature: MSignature(
                    u: signingResult.signature.U, 
                    v: signingResult.signature.V, 
                    dtas: signingResult.signature.dtas, 
                    mpinId: signingResult.signature.mpinId, 
                    hash: signingResult.signature.signatureHash, 
                    publicKey: signingResult.signature.publicKey
                ),
                timestamp: Int64((signingResult.timestamp.timeIntervalSince1970))
            )
        } catch {
            var details = [String: Any]()
            
            if let signingError = error as? SigningError {
                details["exceptionCode"] = signingError.flutterExceptionCodeRepresentation
            }

            if case let SigningError.signingFail(signingError) = error, let signingError { 
                details["error"] = signingError.errorDebugDescription       
            }
            
            let pigeonError = self.createPigeonError(error: error, details: details)
            throw pigeonError
        }
    }
    func authenticateWithQrCode(user: MUser, qrCode: String, pin: String) async throws -> Bool {
        let sdkUser = try await getUserOrThrow(userId: user.userId)
        
        return try await withCheckedThrowingContinuation({ continuation in 
            MIRACLTrust.getInstance().authenticateWithQRCode(user: sdkUser, qrCode: qrCode) {  pinProcessor in
                pinProcessor(pin)
            } completionHandler: { result, error in
                if let error {
                    var details = [String: Any]()

                    if let authError = error as? AuthenticationError {
                        details["exceptionCode"] = authError.flutterExceptionCodeRepresentation
                    }

                    if case let AuthenticationError.authenticationFail(authenticationError) = error, let authenticationError { 
                        details["error"] = authenticationError.errorDebugDescription       
                    }
                    
                    let pigeonError = self.createPigeonError(error: error, details: details)
                    continuation.resume(throwing:pigeonError)
                } else {
                    continuation.resume(returning: true)
                }
            }
        })
    }
    func authenticateWithLink(user: MUser, link: String, pin: String) async throws -> Bool {
        let sdkUser = try await getUserOrThrow(userId: user.userId)
        let universalLinkURL = try getUniversalLinkURLOrThrow(link: link)

        return try await withCheckedThrowingContinuation({ continuation in 
            MIRACLTrust.getInstance().authenticateWithUniversalLinkURL(
                user: sdkUser, 
                universalLinkURL: universalLinkURL
            ) { pinProcessor in
                pinProcessor(pin)
            } completionHandler: { result, error in
                if let error {
                    var details = [String: Any]()

                    if let authError = error as? AuthenticationError {
                        details["exceptionCode"] = authError.flutterExceptionCodeRepresentation
                    }

                    if case let AuthenticationError.authenticationFail(authenticationError) = error, let authenticationError { 
                        details["error"] = authenticationError.errorDebugDescription       
                    }
                    
                    let pigeonError = self.createPigeonError(error: error, details: details)
                    continuation.resume(throwing:pigeonError)
                } else {
                    continuation.resume(returning: true)
                }
            }
        })
    }
    func authenticateWithNotificationPayload(payload: [String: String], pin: String) async throws -> Bool {
        return try await withCheckedThrowingContinuation({ continuation in 
            MIRACLTrust.getInstance().authenticateWithPushNotificationPayload(payload: payload) { pinProcessor in
               pinProcessor(pin)
            } completionHandler: { result, error in
                if let error {
                    var details = [String: Any]()

                    if let authError = error as? AuthenticationError {
                        details["exceptionCode"] = authError.flutterExceptionCodeRepresentation
                    }

                    if case let AuthenticationError.authenticationFail(authenticationError) = error, let authenticationError { 
                        details["error"] = authenticationError.errorDebugDescription       
                    }
                    
                    let pigeonError = self.createPigeonError(error: error, details: details)
                    continuation.resume(throwing:pigeonError)
                } else {
                    continuation.resume(returning: true)
                }
            }
        })
    }

    func getAuthenticationSessionDetailsFromQRCode(qrCode: String) async throws -> MAuthenticationSessionDetails {
        try await withCheckedThrowingContinuation({ continuation in
            MIRACLTrust.getInstance().getAuthenticationSessionDetailsFromQRCode(qrCode: qrCode) { authSession, error in
                if let error = error {
                    var details = [String: Any]()

                    if let authenticationSessionError = error as? AuthenticationSessionError {
                    details["exceptionCode"] = authenticationSessionError.flutterExceptionCodeRepresentation
                    }
                    
                    if case let AuthenticationSessionError.getAuthenticationSessionDetailsFail(authenticationSessionError) = error, let authenticationSessionError { 
                    details["error"] = authenticationSessionError.errorDebugDescription       
                    }
                    
                    let pigeonError = self.createPigeonError(error: error, details: details)
                    continuation.resume(throwing: pigeonError)
                } else if let authSession {
                    let mauthSession = MAuthenticationSessionDetails(
                        userId: authSession.userId,
                        projectName: authSession.projectName,
                        projectLogoURL: authSession.projectLogoURL,
                        projectId: authSession.projectId,
                        pinLength: Int64(authSession.pinLength),
                        verificationMethod: MVerificationMethod(rawValue: authSession.verificationMethod.rawValue) ?? .standardEmail ,
                        verificationURL: authSession.verificationURL,
                        verificationCustomText: authSession.verificationCustomText,
                        identityTypeLabel: authSession.identityTypeLabel,
                        quickCodeEnabled: authSession.quickCodeEnabled,
                        identityType: MIdentityType(rawValue:authSession.identityType.rawValue) ?? .email,
                        accessId: authSession.accessId
                    )
                    continuation.resume(returning: mauthSession)
                }
            }
        })
        
    }
    func getAuthenticationSessionDetailsFromLink(link: String) async throws -> MAuthenticationSessionDetails {
        let link = try getUniversalLinkURLOrThrow(link: link)
        
        return try await withCheckedThrowingContinuation({ continuation in
             MIRACLTrust.getInstance().getAuthenticationSessionDetailsFromUniversalLinkURL(universalLinkURL: link) { authSession, error in 
                if let error {
                    var details = [String: Any]()

                    if let authenticationSessionError = error as? AuthenticationSessionError {
                        details["exceptionCode"] = authenticationSessionError.flutterExceptionCodeRepresentation
                    }
                    
                    if case let AuthenticationSessionError.getAuthenticationSessionDetailsFail(authenticationSessionError) = error, let authenticationSessionError { 
                        details["error"] = authenticationSessionError.errorDebugDescription       
                    }
                    
                    let pigeonError = self.createPigeonError(error: error, details: details)
                    continuation.resume(throwing: pigeonError)
                } else if let authSession {
                    let mauthSession = MAuthenticationSessionDetails(
                        userId: authSession.userId,
                        projectName: authSession.projectName,
                        projectLogoURL: authSession.projectLogoURL,
                        projectId: authSession.projectId,
                        pinLength: Int64(authSession.pinLength),
                        verificationMethod: MVerificationMethod(rawValue: authSession.verificationMethod.rawValue) ?? .standardEmail ,
                        verificationURL: authSession.verificationURL,
                        verificationCustomText: authSession.verificationCustomText,
                        identityTypeLabel: authSession.identityTypeLabel,
                        quickCodeEnabled: authSession.quickCodeEnabled,
                        identityType: MIdentityType(rawValue:authSession.identityType.rawValue) ?? .email,
                        accessId: authSession.accessId
                    )
                    continuation.resume(returning: mauthSession)
                }
             }
        })
    }
    
    func getAuthenticationSessionDetailsFromPushNofitifactionPayload(payload: [String: String]) async throws -> MAuthenticationSessionDetails {
        try await withCheckedThrowingContinuation({ continuation in
            MIRACLTrust.getInstance().getAuthenticationSessionDetailsFromPushNotificationPayload(pushNotificationPayload: payload) { authSession, error in
                if let error = error {
                    var details = [String: Any]()

                    if let authenticationSessionError = error as? AuthenticationSessionError {
                        details["exceptionCode"] = authenticationSessionError.flutterExceptionCodeRepresentation
                    }
                    
                    if case let AuthenticationSessionError.getAuthenticationSessionDetailsFail(authenticationSessionError) = error, let authenticationSessionError { 
                        details["error"] = authenticationSessionError.errorDebugDescription       
                    }
                    
                    let pigeonError = self.createPigeonError(error: error, details: details)
                    continuation.resume(throwing: pigeonError)
                } else if let authSession {
                    let mauthSession = MAuthenticationSessionDetails(
                        userId: authSession.userId,
                        projectName: authSession.projectName,
                        projectLogoURL: authSession.projectLogoURL,
                        projectId: authSession.projectId,
                        pinLength: Int64(authSession.pinLength),
                        verificationMethod: MVerificationMethod(rawValue: authSession.verificationMethod.rawValue) ?? .standardEmail ,
                        verificationURL: authSession.verificationURL,
                        verificationCustomText: authSession.verificationCustomText,
                        identityTypeLabel: authSession.identityTypeLabel,
                        quickCodeEnabled: authSession.quickCodeEnabled,
                        identityType: MIdentityType(rawValue:authSession.identityType.rawValue) ?? .email,
                        accessId: authSession.accessId
                    )
                    continuation.resume(returning: mauthSession)
                }
            }
        })
    }
    func getCrossDeviceSessionFromQRCode(qrCode: String) async throws -> MCrossDeviceSession {
        do {
            return try await MIRACLTrust
                .getInstance()
                .getCrossDeviceSessionFromQRCode(qrCode: qrCode)
                .toMCrossDeviceSession()
        } catch {
            var details = [String: Any]()
            
            if let crossDeviceSessionError = error as? CrossDeviceSessionError {
                details["exceptionCode"] = crossDeviceSessionError.flutterExceptionCodeRepresentation
            }
            
            if case let CrossDeviceSessionError.getCrossDeviceSessionFail(crossDeviceSessionError) = error, let crossDeviceSessionError {
                details["error"] = crossDeviceSessionError.errorDebugDescription
            }
            
            let pigeonError = self.createPigeonError(error: error, details: details)
            throw pigeonError
        }
    }
    
    func getCrossDeviceSessionFromLink(link: String) async throws -> MCrossDeviceSession {
        let universalLinkURL = try getUniversalLinkURLOrThrow(link: link)

        do {
            return try await MIRACLTrust
                .getInstance()
                .getCrossDeviceSessionFromUniversalLinkURL(universalLinkURL: universalLinkURL)
                .toMCrossDeviceSession()
        } catch {
            var details = [String: Any]()
            
            if let crossDeviceSessionError = error as? CrossDeviceSessionError {
                details["exceptionCode"] = crossDeviceSessionError.flutterExceptionCodeRepresentation
            }
            
            if case let CrossDeviceSessionError.getCrossDeviceSessionFail(crossDeviceSessionError) = error, let crossDeviceSessionError {
                details["error"] = crossDeviceSessionError.errorDebugDescription
            }
            
            let pigeonError = self.createPigeonError(error: error, details: details)
            throw pigeonError
        }
    }
    
    func getCrossDeviceSessionFromPushNotificationPayload(payload: [String: String]) async throws -> MCrossDeviceSession {
        do {
            return try await MIRACLTrust
                .getInstance()
                .getCrossDeviceSessionFromPushNotificationPayload(pushNotificationPayload: payload)
                .toMCrossDeviceSession()
        } catch {
            var details = [String: Any]()
            
            if let crossDeviceSessionError = error as? CrossDeviceSessionError {
                details["exceptionCode"] = crossDeviceSessionError.flutterExceptionCodeRepresentation
            }
            
            if case let CrossDeviceSessionError.getCrossDeviceSessionFail(crossDeviceSessionError) = error, let crossDeviceSessionError {
                details["error"] = crossDeviceSessionError.errorDebugDescription
            }
            
            let pigeonError = self.createPigeonError(error: error, details: details)
            throw pigeonError
        }
    }
    func authenticateCrossDeviceSession(crossDeviceSession: MCrossDeviceSession, user: MUser, pin: String) async throws {
        do{
            let sdkUser = try await getUserOrThrow(userId: user.userId)
            let session = crossDeviceSession.toCrossDeviceSession()
            try await MIRACLTrust.getInstance().authenticateCrossDeviceSession(
                crossDeviceSession: session, 
                user: sdkUser, 
                didRequestPinHandler: { processPinHandler in 
                    processPinHandler(pin)
                }
            )
        } catch {
            var details = [String: Any]()
            
            if let authError = error as? AuthenticationError {
                details["exceptionCode"] = authError.flutterExceptionCodeRepresentation
            }
            
            if case let AuthenticationError.authenticationFail(authenticationError) = error, let authenticationError {
                details["error"] = authenticationError.errorDebugDescription
            }
            
            let pigeonError = self.createPigeonError(error: error, details: details)
            throw pigeonError;
        }
    }

    func signCrossDeviceSession(crossDeviceSession: MCrossDeviceSession, user: MUser, pin: String) async throws {
        do{
            let sdkUser = try await getUserOrThrow(userId: user.userId)
            let session = crossDeviceSession.toCrossDeviceSession()
            try await MIRACLTrust.getInstance().signCrossDeviceSession(
                crossDeviceSession: session, 
                user: sdkUser, 
                didRequestSigningPinHandler: { processPinHandler in 
                    processPinHandler(pin)
                }
            )
        } catch {
            var details = [String: Any]()
            
            if let signingError = error as? SigningError {
                details["exceptionCode"] = signingError.flutterExceptionCodeRepresentation
            }
            
            if case let SigningError.signingFail(signingError) = error, let signingError {
                details["error"] = signingError.errorDebugDescription
            }
            
            let pigeonError = self.createPigeonError(error: error, details: details)
            throw pigeonError;
        }
    }
    func abortCrossDeviceSession(crossDeviceSession: MCrossDeviceSession) async throws {
        do {
            let crossDeviceSession = crossDeviceSession.toCrossDeviceSession()
            try await MIRACLTrust.getInstance().abortCrossDeviceSession(crossDeviceSession: crossDeviceSession)
        } catch {
            var details = [String: Any]()
            
            if let crossDeviceSessionError = error as? CrossDeviceSessionError {
                details["exceptionCode"] = crossDeviceSessionError.flutterExceptionCodeRepresentation
            }
            
            if case let CrossDeviceSessionError.abortCrossDeviceSessionFail(crossDeviceSessionError) = error, let crossDeviceSessionError {
                details["error"] = crossDeviceSessionError.errorDebugDescription
            }
            
            let pigeonError = self.createPigeonError(error: error, details: details)
            throw pigeonError
        }
    }

    private func createPigeonError(error: any Error, details:[String: Any]? = nil) -> PigeonError {
        PigeonError(
            code: error.errorDebugDescription,
            message: nil,
            details: details
        )
    }

    private func getUserOrThrow(userId: String) async throws -> User {
        let sdkUser: User?
        
        do {
            sdkUser = try await MIRACLTrust.getInstance().getUser(userId: userId)
        } catch {
            throw createPigeonError(error: error)
        }
        
        guard let user = sdkUser else {
            throw PigeonError(code: "USER_NOT_FOUND", message: "User not found", details: nil)
        }
        
        return user
    }

    private func getUniversalLinkURLOrThrow(link: String) throws -> URL {
        let universalLinkURL = URL(string: link)
        if let universalLinkURL {
            return universalLinkURL
        } else {
            throw PigeonError(code: "UNIVERSAL_LINK_INVALID", message: "Universal link URL is not valid", details: nil)
        }
    }
}
