/*
 * Copyright (c) 2022 NetEase, Inc. All rights reserved.
 * Use of this source code is governed by a MIT license that can be
 * found in the LICENSE file.
 */

package com.huixiangjia.chat

import android.util.Log
import com.netease.nimlib.sdk.NIMClient
import com.netease.nimlib.sdk.StatusBarNotificationConfig
import com.netease.nimlib.sdk.StatusBarNotificationFilter
import com.netease.nimlib.sdk.msg.constant.SessionTypeEnum
import com.netease.nimlib.sdk.msg.model.IMMessage

/**
 * 在 SDK 弹出系统通知栏之前拦截 register 系统账号消息。
 * makeNotifyContent 返回 null 只会回退到消息正文，无法阻止通知弹出。
 */
object RegisterNotificationFilterHelper {
    private const val TAG = "RegisterNotificationFilter"
    private const val REGISTER_ACCOUNT = "register"

    @Volatile
    private var installed = false

    private val filter = object : StatusBarNotificationFilter {
        override fun apply(message: IMMessage): StatusBarNotificationFilter.FilterPolicy {
            return if (shouldSuppress(message)) {
                StatusBarNotificationFilter.FilterPolicy.DENY
            } else {
                StatusBarNotificationFilter.FilterPolicy.DEFAULT
            }
        }
    }

    fun installIfNeeded() {
        if (installed) {
            return
        }
        try {
            val existing = NIMClient.getSDKOptions()?.statusBarNotificationConfig
            val config = existing ?: StatusBarNotificationConfig()
            config.notificationFilter = filter
            NIMClient.updateStatusBarNotificationConfig(config)
            installed = true
            Log.i(TAG, "register notification filter installed")
        } catch (throwable: Throwable) {
            Log.w(TAG, "install register notification filter failed", throwable)
        }
    }

    private fun shouldSuppress(message: IMMessage): Boolean {
        val fromAccount = message.fromAccount
        if (!fromAccount.isNullOrBlank() &&
            fromAccount.lowercase() == REGISTER_ACCOUNT
        ) {
            return true
        }
        if (message.sessionType == SessionTypeEnum.P2P) {
            val sessionId = message.sessionId
            if (!sessionId.isNullOrBlank() &&
                sessionId.lowercase() == REGISTER_ACCOUNT
            ) {
                return true
            }
        }
        val content = message.content
        if (!content.isNullOrBlank() && content.contains("get_balance_logs")) {
            return true
        }
        return false
    }
}
