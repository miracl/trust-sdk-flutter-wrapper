package com.miracl.trust.flutter_miracl_sdk

import android.content.Context
import android.net.Uri
import androidx.core.net.toUri
import com.miracl.trust.MIRACLError
import com.miracl.trust.MIRACLSuccess
import com.miracl.trust.MIRACLTrust
import com.miracl.trust.configuration.Configuration
import com.miracl.trust.model.User
import com.miracl.trust.util.log.Logger
import com.miracl.trust.registration.ActivationTokenErrorResponse
import com.miracl.trust.registration.ActivationTokenException
import com.miracl.trust.registration.VerificationException
import com.miracl.trust.signing.SigningException
import com.miracl.trust.authentication.AuthenticationException
import com.miracl.trust.registration.QuickCodeException
import com.miracl.trust.session.AuthenticationSessionException
import com.miracl.trust.session.CrossDeviceSessionException
import com.miracl.trust.session.CrossDeviceSession
import com.miracl.trust.registration.RegistrationException
import com.miracl.trust.configuration.ConfigurationException
import com.miracl.trust.flutter_miracl_sdk.FlutterLogger
import com.miracl.trust.flutter_miracl_sdk.MLogger
import com.miracl.trust.delegate.PinProvider

import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlinx.coroutines.suspendCancellableCoroutine

import java.util.*

class SdkHandler {
    suspend fun initSdk(
        config: MConfiguration,
        mLogger: MLogger, 
        context: Context
    ) {
        try {
            val configurationBuilder = if (config.projectUrl!= null) {
                Configuration.Builder(config.projectId, config.projectUrl)
            } else {
                Configuration.Builder(config.projectId)
            }

            configurationBuilder
                .applicationInfo(config.applicationInfo)
                .logger(FlutterLogger(mLogger))
            
            val configuration = configurationBuilder.build()
    
            MIRACLTrust.configure(context, configuration)
        } catch (exception: ConfigurationException) {
            val details = mutableMapOf<String, Any?>()
            details["exceptionCode"] = exception.flutterExceptionCodeRepresentation

            throw mapExceptionToFlutter(exception, details)
        }      
    }

    suspend fun sendVerificationMail(
        userId: String
    ): MEmailVerificationResponse { 
        val result = MIRACLTrust.getInstance().sendVerificationEmail(userId)
        when(result) {
            is MIRACLSuccess -> {
                val response = result.value
                val mEmailVerificationResponse = MEmailVerificationResponse(
                    response.backoff,
                    MEmailVerificationMethod.ofRaw(response.method.ordinal) ?: MEmailVerificationMethod.LINK,
                )
                return mEmailVerificationResponse
            }
            is MIRACLError -> {
                val error = result.value
                val details = mutableMapOf<String, Any?>()
                details["exceptionCode"] = error.flutterExceptionCodeRepresentation

                if (error is VerificationException.RequestBackoff) {
                    details["backoff"] = error.backoff
                }

                if (error is VerificationException.VerificationFail && error.cause != null) {
                    details["error"] = error.cause.toString()
                }

                throw mapExceptionToFlutter(result.value, details)
            }
        }
    }

    suspend fun sendVerificationMail(
        userId: String,
        crossDeviceSession: MCrossDeviceSession
    ): MEmailVerificationResponse {
        val session = crossDeviceSession.toCrossDeviceSession
        val result = MIRACLTrust.getInstance().sendVerificationEmail(userId, session)
        when(result) {
            is MIRACLSuccess -> {
                val response = result.value
                val mEmailVerificationResponse = MEmailVerificationResponse(
                    response.backoff,
                    MEmailVerificationMethod.ofRaw(response.method.ordinal) ?: MEmailVerificationMethod.LINK,
                )
                return mEmailVerificationResponse
            }
            is MIRACLError -> {
                val error = result.value
                val details = mutableMapOf<String, Any?>()
                details["exceptionCode"] = error.flutterExceptionCodeRepresentation

                if (error is VerificationException.RequestBackoff) {
                    details["backoff"] = error.backoff
                }

                if (error is VerificationException.VerificationFail && error.cause != null) {
                    details["error"] = error.cause.toString()
                }
                
                throw mapExceptionToFlutter(result.value, details)
            }
        }
    }

    suspend fun updateProjectSettings(
        projectId: String, 
        projectUrl: String
    ) {
        try {
            MIRACLTrust.getInstance().updateProjectSettings(projectId, projectUrl)
        } catch (exception: ConfigurationException) {
            val details = mutableMapOf<String, Any?>()
            details["exceptionCode"] = exception.flutterExceptionCodeRepresentation
            
            throw mapExceptionToFlutter(exception, details)
        }        
    }

    suspend fun setProjectId(
        projectId: String
    ) {
        try {
            MIRACLTrust.getInstance().setProjectId(projectId)
        } catch (exception: ConfigurationException) {
            val details = mutableMapOf<String, Any?>()
            details["exceptionCode"] = exception.flutterExceptionCodeRepresentation

            throw mapExceptionToFlutter(exception, details)
        }        
    }

    suspend fun getActivationToken(
        verificationUri: String 
    ): MActivationTokenResponse {
        val result = MIRACLTrust.getInstance().getActivationToken(Uri.parse(verificationUri))
        when(result) {
            is MIRACLSuccess -> {
                return MActivationTokenResponse(
                    result.value.projectId,
                    result.value.accessId,
                    result.value.userId,
                    result.value.activationToken,
                )
            }
            is MIRACLError -> {
                val error = result.value
                val details = mutableMapOf<String, Any?>()

                details["exceptionCode"] = error.flutterExceptionCodeRepresentation
                if (error is ActivationTokenException.UnsuccessfulVerification) {
                    val activationTokenErrorResponse = error.activationTokenErrorResponse
                    if (activationTokenErrorResponse != null) {
                        val mActivationTokenErrorResponse = MActivationTokenErrorResponse(
                            activationTokenErrorResponse.projectId,
                            activationTokenErrorResponse.accessId,
                            activationTokenErrorResponse.userId
                        )
                        details["activationTokenErrorResponse"] = mActivationTokenErrorResponse
                    }
                }

                if (error is ActivationTokenException.GetActivationTokenFail && error.cause != null) {
                    details["error"] = error.cause.toString()
                }

                throw mapExceptionToFlutter(result.value, details)
            }
        }
    }
    
    suspend fun register(
        userId: String,
        activationToken: String,
        pin: String,
        pushToken: String?
    ) : MUser {
        val result = MIRACLTrust.getInstance().register(userId, activationToken, pinProvider = { it.consume(pin) }, pushToken)

        when(result) {
            is MIRACLSuccess -> {
                return userToMUser(result.value)
            }
            is MIRACLError -> {
                val error = result.value
                val details = mutableMapOf<String, Any?>()
                details["exceptionCode"] = error.flutterExceptionCodeRepresentation

                if (error is RegistrationException.RegistrationFail && error.cause != null) {
                    details["error"] = error.cause.toString()
                }
                throw mapExceptionToFlutter(result.value, details)
            }
        }
    }

    suspend fun authenticate(user: MUser, pin: String): String {
        val miraclTrust = MIRACLTrust.getInstance()
        val miraclUser = getUserOrThrow(user.userId)
        val result = miraclTrust.authenticate(miraclUser, { it.consume(pin) })

        when(result) {
            is MIRACLSuccess -> {
                return result.value
            }
            is MIRACLError -> {
                val error = result.value
                val details = mutableMapOf<String, Any?>()

                details["exceptionCode"] = error.flutterExceptionCodeRepresentation
                if (error is AuthenticationException.AuthenticationFail && error.cause != null) {
                    details["error"] = error.cause.toString()
                }
                throw mapExceptionToFlutter(result.value, details)
            }
        }
    }

    suspend fun generateQuickCode(userId: String, pin: String): MQuickCode {
        val miraclTrust = MIRACLTrust.getInstance()
        val miraclUser = getUserOrThrow(userId)

        val result = miraclTrust.generateQuickCode(miraclUser, pinProvider = { it.consume(pin) })
        when(result){
             is MIRACLSuccess -> {
                return MQuickCode(
                    result.value.code,
                    result.value.expireTime,
                    result.value.ttlSeconds.toLong(),
                )
             }
             is MIRACLError -> {
                val error = result.value
                val details = mutableMapOf<String, Any?>()

                details["exceptionCode"] = error.flutterExceptionCodeRepresentation
                if (error is QuickCodeException.GenerationFail && error.cause != null) {
                    details["error"] = error.cause.toString()
                }

                throw mapExceptionToFlutter(result.value, details)
            }
        }
    }

    suspend fun getActivationToken(
        userId: String,
        code: String
    ): MActivationTokenResponse {
        val result = MIRACLTrust.getInstance().getActivationToken(userId, code)
        when(result) {
            is MIRACLSuccess -> {
                return MActivationTokenResponse(
                    result.value.projectId,
                    result.value.accessId,
                    result.value.userId,
                    result.value.activationToken,
                )
            }
            is MIRACLError -> {
                val error = result.value
                val details = mutableMapOf<String, Any?>()

                details["exceptionCode"] = error.flutterExceptionCodeRepresentation
                if (error is ActivationTokenException.UnsuccessfulVerification) {
                    val activationTokenErrorResponse = error.activationTokenErrorResponse
                    if (activationTokenErrorResponse != null) {
                        val mActivationTokenErrorResponse = MActivationTokenErrorResponse(
                            activationTokenErrorResponse.projectId,
                            activationTokenErrorResponse.accessId,
                            activationTokenErrorResponse.userId
                        )
                        details["activationTokenErrorResponse"] = mActivationTokenErrorResponse
                    }
                }

                if (error is ActivationTokenException.GetActivationTokenFail && error.cause != null) {
                    details["error"] = error.cause.toString()
                }

                throw mapExceptionToFlutter(result.value, details)
            }
        }
    }

    suspend fun getCrossDeviceSessionFromQRCode(
        qrCode: String
    ): MCrossDeviceSession {
        val result = MIRACLTrust.getInstance().getCrossDeviceSessionFromQRCode(qrCode)
        when (result) {
            is MIRACLSuccess -> {
                return result.value.toMCrossDeviceSession
            }

            is MIRACLError -> {
                val error = result.value
                val details = mutableMapOf<String, Any?>()

                details["exceptionCode"] = error.flutterExceptionCodeRepresentation
                if (error is CrossDeviceSessionException.GetCrossDeviceSessionFail && error.cause != null) {
                    details["error"] = error.cause.toString()
                }
                throw mapExceptionToFlutter(error, details)
            }
        }
    }

    suspend fun getCrossDeviceSessionFromLink(
        link: String
    ): MCrossDeviceSession {
        val result = MIRACLTrust.getInstance().getCrossDeviceSessionFromAppLink(link.toUri())
        when (result) {
            is MIRACLSuccess -> {
                return result.value.toMCrossDeviceSession
            }

            is MIRACLError -> {
                val error = result.value
                val details = mutableMapOf<String, Any?>()

                details["exceptionCode"] = error.flutterExceptionCodeRepresentation
                if (error is CrossDeviceSessionException.GetCrossDeviceSessionFail && error.cause != null) {
                    details["error"] = error.cause.toString()
                }
                throw mapExceptionToFlutter(error, details)
            }
        }
    }

    suspend fun getCrossDeviceSessionFromPushNotificationPayload(
        payload: Map<String, String>
    ): MCrossDeviceSession {
        val result = MIRACLTrust.getInstance().getCrossDeviceSessionFromNotificationPayload(payload)
        when (result) {
            is MIRACLSuccess -> {
                return result.value.toMCrossDeviceSession
            }

            is MIRACLError -> {
                val error = result.value
                val details = mutableMapOf<String, Any?>()

                details["exceptionCode"] = error.flutterExceptionCodeRepresentation
                if (error is CrossDeviceSessionException.GetCrossDeviceSessionFail && error.cause != null) {
                    details["error"] = error.cause.toString()
                }
                throw mapExceptionToFlutter(error, details)
            }
        }
    }

    suspend fun authenticateCrossDeviceSession(
        crossDeviceSession: MCrossDeviceSession,
        user: MUser,
        pin: String
    ) {
        val user = getUserOrThrow(user.userId)
        val crossDeviceSession = crossDeviceSession.toCrossDeviceSession
        val result = MIRACLTrust.getInstance().authenticateCrossDeviceSession(
            crossDeviceSession = crossDeviceSession,
            user = user,
            pinProvider = { it.consume(pin) }
        )

        if (result is MIRACLError) {
            val error = result.value
            val details = mutableMapOf<String, Any?>()

            details["exceptionCode"] = error.flutterExceptionCodeRepresentation
            if (error is AuthenticationException.AuthenticationFail && error.cause != null) {
                details["error"] = error.cause.toString()
            }

            throw mapExceptionToFlutter(error, details)              
        }
    }

    suspend fun signCrossDeviceSession(
        crossDeviceSession: MCrossDeviceSession,
        user: MUser,
        pin: String
    ) {
        val user = getUserOrThrow(user.userId)
        val crossDeviceSession = crossDeviceSession.toCrossDeviceSession
        val result = MIRACLTrust.getInstance().signCrossDeviceSession(
            crossDeviceSession = crossDeviceSession,
            user = user,
            pinProvider = { it.consume(pin) }
        )

        if (result is MIRACLError) {
            val error = result.value
            val details = mutableMapOf<String, Any?>()

            details["exceptionCode"] = error.flutterExceptionCodeRepresentation
            if (error is SigningException.SigningFail && error.cause != null) {
                details["error"] = error.cause.toString()
            }

            throw mapExceptionToFlutter(error, details)              
        }
    }

    suspend fun abortCrossDeviceSession(
        crossDeviceSession: MCrossDeviceSession
    ) {
        val session = crossDeviceSession.toCrossDeviceSession
        val result = MIRACLTrust.getInstance().abortCrossDeviceSession(session) 

        if (result is MIRACLError) {
            val error = result.value
            val details = mutableMapOf<String, Any?>()

            details["exceptionCode"] = error.flutterExceptionCodeRepresentation
            if (error is CrossDeviceSessionException.GetCrossDeviceSessionFail && error.cause != null) {
                details["error"] = error.cause.toString()
            }
            throw mapExceptionToFlutter(error, details)
        }
    }

    suspend fun getAuthenticationSessionDetailsFromQRCode(
        qrCode: String
    ): MAuthenticationSessionDetails = suspendCancellableCoroutine { continuation ->
        MIRACLTrust.getInstance().getAuthenticationSessionDetailsFromQRCode(qrCode) { result ->
            when (result) {
                is MIRACLSuccess -> {
                    val value = result.value
                    continuation.resume(
                        MAuthenticationSessionDetails(
                            value.userId,
                            value.projectName,
                            value.projectLogoUrl,
                            value.projectId,
                            value.pinLength.toLong(),
                            MVerificationMethod.ofRaw(value.verificationMethod.ordinal)
                                ?: MVerificationMethod.STANDARD_EMAIL,
                            value.verificationUrl,
                            value.verificationCustomText,
                            value.identityTypeLabel,
                            value.quickCodeEnabled,
                            MIdentityType.ofRaw(value.identityType.ordinal)
                                ?: MIdentityType.EMAIL,
                            value.accessId
                        )
                    )
                }
                is MIRACLError -> {
                    val error = result.value
                    val details = mutableMapOf<String, Any?>(
                        "exceptionCode" to error.flutterExceptionCodeRepresentation
                    )

                    if (error is AuthenticationSessionException.GetAuthenticationSessionDetailsFail && error.cause != null) {
                        details["error"] = error.cause.toString()
                    }

                    continuation.resumeWithException(
                        mapExceptionToFlutter(error, details)
                    )
                }
            }
        }
    }

    suspend fun getAuthenticationSessionDetailsFromLink(
        link: String
    ): MAuthenticationSessionDetails = suspendCancellableCoroutine { continuation ->
        MIRACLTrust.getInstance().getAuthenticationSessionDetailsFromAppLink(Uri.parse(link)) { result ->
            when (result) {
                is MIRACLSuccess -> {
                    val value = result.value
                    continuation.resume(
                        MAuthenticationSessionDetails(
                            value.userId,
                            value.projectName,
                            value.projectLogoUrl,
                            value.projectId,
                            value.pinLength.toLong(),
                            MVerificationMethod.ofRaw(value.verificationMethod.ordinal)
                                ?: MVerificationMethod.STANDARD_EMAIL,
                            value.verificationUrl,
                            value.verificationCustomText,
                            value.identityTypeLabel,
                            value.quickCodeEnabled,
                            MIdentityType.ofRaw(value.identityType.ordinal)
                                ?: MIdentityType.EMAIL,
                            value.accessId
                        )
                    )
                }
                is MIRACLError -> {
                    val error = result.value
                    val details = mutableMapOf<String, Any?>(
                        "exceptionCode" to error.flutterExceptionCodeRepresentation
                    )

                    if (error is AuthenticationSessionException.GetAuthenticationSessionDetailsFail && error.cause != null) {
                        details["error"] = error.cause.toString()
                    }

                    continuation.resumeWithException(
                        mapExceptionToFlutter(error, details)
                    )
                }
            }
        }
    }

    suspend fun getAuthenticationSessionDetailsFromPayload(
        payload: Map<String, String>
    ): MAuthenticationSessionDetails = suspendCancellableCoroutine { continuation ->
        MIRACLTrust.getInstance().getAuthenticationSessionDetailsFromNotificationPayload(payload) { result ->
            when (result) {
                is MIRACLSuccess -> {
                    val value = result.value
                    continuation.resume(
                        MAuthenticationSessionDetails(
                            value.userId,
                            value.projectName,
                            value.projectLogoUrl,
                            value.projectId,
                            value.pinLength.toLong(),
                            MVerificationMethod.ofRaw(value.verificationMethod.ordinal)
                                ?: MVerificationMethod.STANDARD_EMAIL,
                            value.verificationUrl,
                            value.verificationCustomText,
                            value.identityTypeLabel,
                            value.quickCodeEnabled,
                            MIdentityType.ofRaw(value.identityType.ordinal)
                                ?: MIdentityType.EMAIL,
                            value.accessId
                        )
                    )
                }
                is MIRACLError -> {
                    val error = result.value
                    val details = mutableMapOf<String, Any?>(
                        "exceptionCode" to error.flutterExceptionCodeRepresentation
                    )

                    if (error is AuthenticationSessionException.GetAuthenticationSessionDetailsFail && error.cause != null) {
                        details["error"] = error.cause.toString()
                    }

                    continuation.resumeWithException(
                        mapExceptionToFlutter(error, details)
                    )
                }
            }
        }
    }

    suspend fun authenticateWithQRCode(
        userId: String,
        qrCode: String,
        pin: String
    ): Boolean {
        val user = getUserOrThrow(userId)
        return suspendCancellableCoroutine<Boolean> { continuation ->
            MIRACLTrust.getInstance().authenticateWithQRCode(
                user,
                qrCode,
                { pinHandler -> pinHandler.consume(pin) }
            ) { result ->
                when (result) {
                    is MIRACLSuccess -> {
                        continuation.resume(true)
                    }
                    is MIRACLError -> {
                        val error = result.value
                        val details = mutableMapOf<String, Any?>(
                            "exceptionCode" to error.flutterExceptionCodeRepresentation
                        )

                        if (error is AuthenticationException.AuthenticationFail && error.cause != null) {
                            details["error"] = error.cause.toString()
                        }

                        continuation.resumeWithException(
                            mapExceptionToFlutter(error, details)
                        )
                    }
                }
            }
        }
    }

    suspend fun authenticateWithAppLink(
        userId: String,
        link: String,
        pin: String
    ): Boolean {
        val user = getUserOrThrow(userId)
        return suspendCancellableCoroutine<Boolean> { continuation ->
            MIRACLTrust.getInstance().authenticateWithAppLink(
                user,
                 Uri.parse(link),
                { pinHandler -> pinHandler.consume(pin) }
            ) { result ->
                when (result) {
                    is MIRACLSuccess -> {
                        continuation.resume(true)
                    }
                    is MIRACLError -> {
                        val error = result.value
                        val details = mutableMapOf<String, Any?>(
                            "exceptionCode" to error.flutterExceptionCodeRepresentation
                        )

                        if (error is AuthenticationException.AuthenticationFail && error.cause != null) {
                            details["error"] = error.cause.toString()
                        }

                        continuation.resumeWithException(
                            mapExceptionToFlutter(error, details)
                        )
                    }
                }
            }
        }
    }

    suspend fun authenticateWithPayload(
        payload: Map<String, String>,
        pin: String
    ): Boolean {
        return suspendCancellableCoroutine<Boolean> { continuation ->
            MIRACLTrust.getInstance().authenticateWithNotificationPayload(
                payload,
                { pinHandler -> pinHandler.consume(pin) }
            ) { result ->
                when (result) {
                    is MIRACLSuccess -> {
                        continuation.resume(true)
                    }
                    is MIRACLError -> {
                        val error = result.value
                        val details = mutableMapOf<String, Any?>(
                            "exceptionCode" to error.flutterExceptionCodeRepresentation
                        )

                        if (error is AuthenticationException.AuthenticationFail && error.cause != null) {
                            details["error"] = error.cause.toString()
                        }

                        continuation.resumeWithException(
                            mapExceptionToFlutter(error, details)
                        )
                    }
                }
            }
        }
    }

    suspend fun sign(
        userId: String,
        message: ByteArray,
        pin: String
    ): MSigningResult {
        val user = getUserOrThrow(userId)
        val result = MIRACLTrust.getInstance().sign(message, user, { it.consume(pin) })

        when (result) {
            is MIRACLSuccess -> {
                val signature = MSignature(
                    result.value.signature.U,
                    result.value.signature.V, 
                    result.value.signature.dtas, 
                    result.value.signature.mpinId, 
                    result.value.signature.hash, 
                    result.value.signature.publicKey
                )
                val signingResult = MSigningResult(signature, result.value.timestamp.secondsSince1970)
                return signingResult
            }

            is MIRACLError -> {
                val error = result.value
                val details = mutableMapOf<String, Any?>()

                details["exceptionCode"] = error.flutterExceptionCodeRepresentation
                if (error is SigningException.SigningFail && error.cause != null) {
                    details["error"] = error.cause.toString()
                }
                throw mapExceptionToFlutter(error, details)
            }
        }
    }

    suspend fun getUsers(): List<MUser> {
        try {
            return MIRACLTrust.getInstance().getUsers().map { user -> userToMUser(user)}
        } catch (exception: Exception) {
            throw mapExceptionToFlutter(exception)
        }
    }

    suspend fun delete(userId: String) {
        val user = getUserOrThrow(userId)
        try {
            MIRACLTrust.getInstance().delete(user)
        } catch (exception: Exception) {
            throw mapExceptionToFlutter(exception)
        }
    }

    suspend fun getUser(userId: String): MUser? {
        val user = MIRACLTrust.getInstance().getUser(userId)

        if (user != null) {
            return userToMUser(user)
        }

        return null
    }

    private fun userToMUser(user: User) = MUser(
        projectId = user.projectId,
        revoked = user.revoked,
        userId = user.userId,
        pinLength = user.pinLength.toLong(),
        hashedMpinId = user.hashedMpinId
    )

    private fun mapExceptionToFlutter(error: Exception, details: Map<String, Any?>? = null): FlutterError {
        return FlutterError(
            code = error::class.simpleName ?: "" ,
            details = details,
        )
    }

    private suspend fun getUserOrThrow(userId: String): User {
        return MIRACLTrust.getInstance().getUser(userId)
            ?: throw FlutterError(
                code = "UserNotFound",
                message = "User with the specified userId was not found.",
                details = null,
            )
    }

}