package com.example.testapp

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return

        Log.d("BootReceiver", "Received action: $action")

        if (
            action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_LOCKED_BOOT_COMPLETED ||
            action == "android.intent.action.QUICKBOOT_POWERON" ||
            action == "com.htc.intent.action.QUICKBOOT_POWERON"
        ) {
            try {
                //đối với android 10+ (API 29+) cần delay một chút
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    //sử dụng handler để delay việc khởi chạy
                    android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                        launchMainActivity(context)
                    }, 3000) //delay 3 giây
                } else {
                    launchMainActivity(context)
                }
            } catch (e: Exception) {
                Log.e("BootReceiver", "Error launching app: ${e.message}", e)
            }
        }
    }

    private fun launchMainActivity(context: Context) {
        try {
            val launchIntent = Intent(context, MainActivity::class.java).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
                )
            }
            context.startActivity(launchIntent)
            Log.d("BootReceiver", "MainActivity launched successfully")
        } catch (e: Exception) {
            Log.e("BootReceiver", "Failed to launch MainActivity: ${e.message}", e)
        }
    }
}