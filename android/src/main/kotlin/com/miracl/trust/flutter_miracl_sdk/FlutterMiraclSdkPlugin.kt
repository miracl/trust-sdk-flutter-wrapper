package com.miracl.trust.flutter_miracl_sdk

import android.app.Activity
import android.content.Context
import androidx.annotation.NonNull
import com.miracl.trust.MIRACLError
import com.miracl.trust.MIRACLSuccess

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import kotlinx.coroutines.CoroutineScope
import kotlin.coroutines.suspendCoroutine

/** FlutterMiraclSdkPlugin */
class FlutterMiraclSdkPlugin : FlutterPlugin, MiraclSdk {
    private lateinit var context: Context
    private var sdkHandler = SdkHandler();
    private lateinit var mLogger: MLogger

    override fun onAttachedToEngine(@NonNull flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        MiraclSdk.setUp(flutterPluginBinding.binaryMessenger, this)
        mLogger = MLogger(flutterPluginBinding.binaryMessenger)
        context = flutterPluginBinding.applicationContext
    }

    override fun onDetachedFromEngine(@NonNull binding: FlutterPlugin.FlutterPluginBinding) {
        
    }

    override suspend fun initSdk(configuration: MConfiguration) {
        sdkHandler.initSdk(configuration, mLogger, context)
    }
    override suspend fun updateProjectSettings(projectId: String, projectUrl: String) {
         sdkHandler.updateProjectSettings(projectId, projectUrl)
    }
    override suspend fun setProjectId(projectId: String) {
        sdkHandler.setProjectId(projectId)
    }
    override suspend fun sendVerificationEmail(
        userId: String, 
        crossDeviceSession: MCrossDeviceSession?
    ): MEmailVerificationResponse {
        val response: MEmailVerificationResponse
        if (crossDeviceSession != null) {
            response = sdkHandler.sendVerificationMail(userId, crossDeviceSession)
        } else {
            response = sdkHandler.sendVerificationMail(userId)
        }

        return response
    }
    override suspend fun getActivationTokenByURI(uri: String): MActivationTokenResponse {
        return sdkHandler.getActivationToken(uri)
    }
    override suspend fun getActivationTokenByUserIdAndCode(userId: String, code: String): MActivationTokenResponse {
         return sdkHandler.getActivationToken(userId, code)
    }
    override suspend fun getUsers(): List<MUser> {
          return sdkHandler.getUsers()
    }
    override suspend fun register(userId: String, activationToken: String, pin: String, pushToken: String?): MUser {
         return sdkHandler.register(userId, activationToken, pin, pushToken)
    }
    override suspend fun authenticate(user: MUser, pin: String): String {
         return sdkHandler.authenticate(user, pin)
    }
    override suspend fun delete(user: MUser) {
         return sdkHandler.delete(user.userId)
    }
    override suspend fun getUser(userId: String): MUser? {
          return sdkHandler.getUser(userId)
    }
    override suspend fun generateQuickCode(user: MUser, pin: String): MQuickCode {
         return sdkHandler.generateQuickCode(user.userId, pin)
    }
    override suspend fun sign(user: MUser, message: ByteArray, pin: String): MSigningResult {
         return sdkHandler.sign(user.userId, message, pin)
    }
    override suspend fun authenticateWithQrCode(user: MUser, qrCode: String, pin: String): Boolean {
         return sdkHandler.authenticateWithQRCode(user.userId, qrCode, pin)
    }
    override suspend fun authenticateWithLink(user: MUser, link: String, pin: String): Boolean {
          return sdkHandler.authenticateWithAppLink(user.userId, link, pin)
    }
    override suspend fun authenticateWithNotificationPayload(payload: Map<String, String>, pin: String): Boolean {
         return sdkHandler.authenticateWithPayload(payload, pin)
    }
    override suspend fun getAuthenticationSessionDetailsFromQRCode(qrCode: String): MAuthenticationSessionDetails {
        return sdkHandler.getAuthenticationSessionDetailsFromQRCode(qrCode)
    }
    override suspend fun getAuthenticationSessionDetailsFromLink(link: String): MAuthenticationSessionDetails {
         return sdkHandler.getAuthenticationSessionDetailsFromLink(link)
    }
    override suspend fun getAuthenticationSessionDetailsFromPushNofitifactionPayload(payload: Map<String, String>): MAuthenticationSessionDetails {
         return sdkHandler.getAuthenticationSessionDetailsFromPayload(payload)
    }
    override suspend fun getCrossDeviceSessionFromQRCode(qrCode: String): MCrossDeviceSession {
         return sdkHandler.getCrossDeviceSessionFromQRCode(qrCode)
    }
    override suspend fun getCrossDeviceSessionFromLink(link: String): MCrossDeviceSession {
         return sdkHandler.getCrossDeviceSessionFromLink(link)
    }
    override suspend fun getCrossDeviceSessionFromPushNotificationPayload(
        payload: Map<String, String>
    ): MCrossDeviceSession {
         return sdkHandler.getCrossDeviceSessionFromPushNotificationPayload(payload)
    }
    override suspend fun authenticateCrossDeviceSession(crossDeviceSession: MCrossDeviceSession, user: MUser, pin: String) {
         sdkHandler.authenticateCrossDeviceSession(crossDeviceSession, user, pin)
    }
    override suspend fun signCrossDeviceSession(crossDeviceSession: MCrossDeviceSession, user: MUser, pin: String) {
         sdkHandler.signCrossDeviceSession(crossDeviceSession, user, pin)
    }
    override suspend fun abortCrossDeviceSession(crossDeviceSession: MCrossDeviceSession) {
        sdkHandler.abortCrossDeviceSession(crossDeviceSession)
    }

}
