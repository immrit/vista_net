package com.example.vista_net

import android.util.Log
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import ir.cafebazaar.poolakey.Payment
import ir.cafebazaar.poolakey.config.PaymentConfiguration
import ir.cafebazaar.poolakey.config.SecurityCheck
import ir.cafebazaar.poolakey.request.PurchaseRequest
import java.util.concurrent.atomic.AtomicBoolean

class MainActivity : FlutterFragmentActivity() {
    private val channelName = "ir.immrit.vista_net/bazaar_payment"
    private lateinit var payment: Payment

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "initialize" -> {
                    val rsaKey = call.argument<String>("rsaKey") ?: ""
                    initializePayment(rsaKey, result)
                }
                "purchaseProduct" -> {
                    val productId = call.argument<String>("productId") ?: ""
                    val payload = call.argument<String>("payload") ?: ""
                    purchaseProduct(productId, payload, result)
                }
                "consumeProduct" -> {
                    val purchaseToken = call.argument<String>("purchaseToken") ?: ""
                    consumeProduct(purchaseToken, result)
                }
                "subscribeProduct" -> {
                    val productId = call.argument<String>("productId") ?: ""
                    val payload = call.argument<String>("payload") ?: ""
                    subscribeProduct(productId, payload, result)
                }
                "queryPurchasedProducts" -> {
                    queryPurchasedProducts(result)
                }
                "disconnect" -> {
                    result.success(true)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    private fun respondOnce(result: MethodChannel.Result, block: (MethodChannel.Result) -> Unit) {
        val responded = AtomicBoolean(false)
        val safeResult = object : MethodChannel.Result {
            override fun success(value: Any?) {
                if (responded.compareAndSet(false, true)) result.success(value)
            }

            override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
                if (responded.compareAndSet(false, true)) result.error(errorCode, errorMessage, errorDetails)
            }

            override fun notImplemented() {
                if (responded.compareAndSet(false, true)) result.notImplemented()
            }
        }
        block(safeResult)
    }

    private fun initializePayment(rsaKey: String, result: MethodChannel.Result) {
        respondOnce(result) { safeResult ->
            try {
                val securityCheck = if (rsaKey.isBlank()) {
                    SecurityCheck.Disable
                } else {
                    SecurityCheck.Enable(rsaPublicKey = rsaKey)
                }
                val paymentConfig = PaymentConfiguration(localSecurityCheck = securityCheck)
                payment = Payment(context = this, config = paymentConfig)

                payment.connect {
                    connectionSucceed {
                        safeResult.success(true)
                    }
                    connectionFailed { throwable ->
                        safeResult.error("CONNECTION_FAILED", "Failed to connect to Bazaar", throwable.message)
                    }
                    disconnected {
                        Log.w("VistaNetBilling", "Bazaar payment connection disconnected")
                    }
                }
            } catch (t: Throwable) {
                safeResult.error("INIT_FAILED", "Payment initialization error", t.message)
            }
        }
    }

    private fun purchaseProduct(productId: String, payload: String, result: MethodChannel.Result) {
        if (!::payment.isInitialized) {
            result.error("NOT_INITIALIZED", "Payment is not initialized", null)
            return
        }
        respondOnce(result) { safeResult ->
            val purchaseRequest = PurchaseRequest(
                productId = productId,
                payload = payload
            )

            payment.purchaseProduct(
                registry = activityResultRegistry,
                request = purchaseRequest
            ) {
                purchaseSucceed { purchaseEntity ->
                    val purchaseMap = mapOf(
                        "orderId" to purchaseEntity.orderId,
                        "purchaseToken" to purchaseEntity.purchaseToken,
                        "payload" to purchaseEntity.payload,
                        "packageName" to purchaseEntity.packageName,
                        "purchaseState" to purchaseEntity.purchaseState.toString(),
                        "purchaseTime" to purchaseEntity.purchaseTime,
                        "productId" to purchaseEntity.productId
                    )
                    safeResult.success(purchaseMap)
                }
                purchaseCanceled {
                    safeResult.error("PURCHASE_CANCELED", "User canceled purchase", null)
                }
                purchaseFailed { throwable ->
                    safeResult.error("PURCHASE_FAILED", "Purchase failed", throwable.message)
                }
            }
        }
    }

    private fun subscribeProduct(productId: String, payload: String, result: MethodChannel.Result) {
        if (!::payment.isInitialized) {
            result.error("NOT_INITIALIZED", "Payment is not initialized", null)
            return
        }
        respondOnce(result) { safeResult ->
            val purchaseRequest = PurchaseRequest(
                productId = productId,
                payload = payload
            )

            payment.subscribeProduct(
                registry = activityResultRegistry,
                request = purchaseRequest
            ) {
                purchaseSucceed { purchaseEntity ->
                    val purchaseMap = mapOf(
                        "orderId" to purchaseEntity.orderId,
                        "purchaseToken" to purchaseEntity.purchaseToken,
                        "payload" to purchaseEntity.payload,
                        "packageName" to purchaseEntity.packageName,
                        "purchaseState" to purchaseEntity.purchaseState.toString(),
                        "purchaseTime" to purchaseEntity.purchaseTime,
                        "productId" to purchaseEntity.productId
                    )
                    safeResult.success(purchaseMap)
                }
                purchaseCanceled {
                    safeResult.error("PURCHASE_CANCELED", "User canceled subscription", null)
                }
                purchaseFailed { throwable ->
                    safeResult.error("PURCHASE_FAILED", "Subscription failed", throwable.message)
                }
            }
        }
    }

    private fun consumeProduct(purchaseToken: String, result: MethodChannel.Result) {
        if (!::payment.isInitialized) {
            result.error("NOT_INITIALIZED", "Payment is not initialized", null)
            return
        }
        respondOnce(result) { safeResult ->
            payment.consumeProduct(purchaseToken) {
                consumeSucceed {
                    safeResult.success(true)
                }
                consumeFailed { throwable ->
                    safeResult.error("CONSUME_FAILED", "Consume failed", throwable.message)
                }
            }
        }
    }

    private fun queryPurchasedProducts(result: MethodChannel.Result) {
        if (!::payment.isInitialized) {
            result.error("NOT_INITIALIZED", "Payment is not initialized", null)
            return
        }
        respondOnce(result) { safeResult ->
            payment.getPurchasedProducts {
                querySucceed { purchasedList ->
                    val list = purchasedList.map { purchaseEntity ->
                        mapOf(
                            "orderId" to purchaseEntity.orderId,
                            "purchaseToken" to purchaseEntity.purchaseToken,
                            "payload" to purchaseEntity.payload,
                            "packageName" to purchaseEntity.packageName,
                            "purchaseState" to purchaseEntity.purchaseState.toString(),
                            "purchaseTime" to purchaseEntity.purchaseTime,
                            "productId" to purchaseEntity.productId
                        )
                    }
                    safeResult.success(list)
                }
                queryFailed { throwable ->
                    safeResult.error("QUERY_FAILED", "Query purchased products failed", throwable.message)
                }
            }
        }
    }
}
