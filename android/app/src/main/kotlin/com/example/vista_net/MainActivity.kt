package com.example.vista_net

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import ir.cafebazaar.poolakey.Payment
import ir.cafebazaar.poolakey.config.PaymentConfiguration
import ir.cafebazaar.poolakey.config.SecurityCheck
import ir.cafebazaar.poolakey.request.PurchaseRequest
import android.util.Log

class MainActivity : FlutterFragmentActivity() {
    private val CHANNEL = "ir.immrit.vista_net/bazaar_payment"
    private lateinit var payment: Payment

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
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

    private fun initializePayment(rsaKey: String, result: MethodChannel.Result) {
        val securityCheck = SecurityCheck.Enable(rsaPublicKey = rsaKey)
        val paymentConfig = PaymentConfiguration(localSecurityCheck = securityCheck)
        payment = Payment(context = this, config = paymentConfig)
        
        payment.connect {
            connectionSucceed {
                result.success(true)
            }
            connectionFailed { throwable ->
                result.error("CONNECTION_FAILED", "Failed to connect to Bazaar", throwable.message)
            }
            disconnected {
                // Disconnected
            }
        }
    }

    private fun purchaseProduct(productId: String, payload: String, result: MethodChannel.Result) {
        val purchaseRequest = PurchaseRequest(
            productId = productId,
            payload = payload
        )

        payment.purchaseProduct(
            registry = activityResultRegistry,
            request = purchaseRequest
        ) {
            purchaseSucceed { purchaseEntity ->
                // Serialize Purchase entity to Map/JSON
                val purchaseMap = mapOf(
                    "orderId" to purchaseEntity.orderId,
                    "purchaseToken" to purchaseEntity.purchaseToken,
                    "payload" to purchaseEntity.payload,
                    "packageName" to purchaseEntity.packageName,
                    "purchaseState" to purchaseEntity.purchaseState.toString(),
                    "purchaseTime" to purchaseEntity.purchaseTime,
                    "productId" to purchaseEntity.productId
                )
                result.success(purchaseMap)
            }
            purchaseCanceled {
                result.error("PURCHASE_CANCELED", "User canceled purchase", null)
            }
            purchaseFailed { throwable ->
                result.error("PURCHASE_FAILED", "Purchase failed", throwable.message)
            }
        }
    }

    private fun subscribeProduct(productId: String, payload: String, result: MethodChannel.Result) {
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
                result.success(purchaseMap)
            }
            purchaseCanceled {
                result.error("PURCHASE_CANCELED", "User canceled subscription", null)
            }
            purchaseFailed { throwable ->
                result.error("PURCHASE_FAILED", "Subscription failed", throwable.message)
            }
        }
    }

    private fun consumeProduct(purchaseToken: String, result: MethodChannel.Result) {
        payment.consumeProduct(purchaseToken) {
            consumeSucceed {
                result.success(true)
            }
            consumeFailed { throwable ->
                result.error("CONSUME_FAILED", "Consume failed", throwable.message)
            }
        }
    }

    private fun queryPurchasedProducts(result: MethodChannel.Result) {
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
                result.success(list)
            }
            queryFailed { throwable ->
                result.error("QUERY_FAILED", "Query purchased products failed", throwable.message)
            }
        }
    }
}
