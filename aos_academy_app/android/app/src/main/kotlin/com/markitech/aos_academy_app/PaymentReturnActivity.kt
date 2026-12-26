package com.markitech.aos_academy_app

import android.app.Activity
import android.content.Intent
import android.os.Bundle

/**
 * Comes back to the app after paying on Razorpay (AD-5). CLEAR_TOP closes the
 * payment page lying over the app, and the Payment screen under it shows Paid.
 * Not a link straight to MainActivity: that would start the app a second time.
 */
class PaymentReturnActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        startActivity(
            Intent(this, MainActivity::class.java).addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP,
            ),
        )
        finish()
    }
}
