package com.tabla.music

import android.view.LayoutInflater
import android.view.View
import android.widget.Button
import android.widget.ImageView
import android.widget.RatingBar
import android.widget.TextView
import com.google.android.libraries.ads.mobile.sdk.common.AdChoicesView
import com.google.android.libraries.ads.mobile.sdk.nativead.NativeAd
import com.google.android.libraries.ads.mobile.sdk.nativead.NativeAdView
import io.flutter.plugins.googlemobileads.NativeAdFactory

class TablaNativeAdFactory(
    private val layoutInflater: LayoutInflater,
) : NativeAdFactory {

    companion object {
        const val FACTORY_ID = "tabla_bottom_native_ad"
    }

    override fun createNativeAd(
        nativeAd: NativeAd,
        customOptions: MutableMap<String, Any>?,
    ): NativeAdView {
        val adView = layoutInflater.inflate(
            R.layout.native_ad_bottom_bar,
            null,
        ) as NativeAdView

        val iconView = adView.findViewById<ImageView>(R.id.ad_app_icon)
        val headlineView = adView.findViewById<TextView>(R.id.ad_headline)
        val bodyView = adView.findViewById<TextView>(R.id.ad_body)
        val advertiserView = adView.findViewById<TextView>(R.id.ad_advertiser)
        val starRatingView = adView.findViewById<RatingBar>(R.id.ad_stars)
        val ctaButton = adView.findViewById<Button>(R.id.ad_call_to_action)
        val adChoicesView = adView.findViewById<AdChoicesView>(R.id.ad_choices)

        adView.iconView = iconView
        adView.headlineView = headlineView
        adView.bodyView = bodyView
        adView.advertiserView = advertiserView
        adView.starRatingView = starRatingView
        adView.callToActionView = ctaButton
        adView.adChoicesView = adChoicesView

        headlineView.text = nativeAd.headline ?: ""

        val iconDrawable = nativeAd.icon?.drawable
        if (iconDrawable != null) {
            iconView.setImageDrawable(iconDrawable)
            iconView.clipToOutline = true
            iconView.visibility = View.VISIBLE
        } else {
            iconView.visibility = View.GONE
        }

        val starRating = nativeAd.starRating
        if (starRating != null && starRating > 0.0) {
            starRatingView.rating = starRating.toFloat()
            starRatingView.visibility = View.VISIBLE
        } else {
            starRatingView.visibility = View.GONE
        }

        val bodyText = nativeAd.body?.trim()
        val advertiserText = nativeAd.advertiser?.trim()
        val storeText = nativeAd.store?.trim()
        when {
            !bodyText.isNullOrEmpty() -> {
                bodyView.text = bodyText
                bodyView.visibility = View.VISIBLE
                advertiserView.visibility = View.GONE
            }
            !advertiserText.isNullOrEmpty() -> {
                bodyView.visibility = View.GONE
                advertiserView.text = advertiserText
                advertiserView.visibility = View.VISIBLE
            }
            !storeText.isNullOrEmpty() -> {
                bodyView.visibility = View.GONE
                adView.storeView = advertiserView
                advertiserView.text = storeText
                advertiserView.visibility = View.VISIBLE
            }
            else -> {
                bodyView.visibility = View.GONE
                advertiserView.visibility = View.GONE
            }
        }

        val ctaText = nativeAd.callToAction?.trim()
        if (!ctaText.isNullOrEmpty()) {
            ctaButton.text = ctaText
            ctaButton.visibility = View.VISIBLE
        } else {
            ctaButton.visibility = View.GONE
        }

        adView.registerNativeAd(nativeAd, null)
        return adView
    }
}
