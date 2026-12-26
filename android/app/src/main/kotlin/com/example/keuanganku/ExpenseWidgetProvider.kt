package com.example.keuanganku

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Shader
import android.net.Uri
import android.os.Bundle
import android.view.Gravity
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import java.io.File
import java.text.NumberFormat
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

class ExpenseWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        ids.forEach { render(context, manager, it) }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context, manager: AppWidgetManager, id: Int, newOptions: Bundle?
    ) {
        render(context, manager, id)
    }

    private fun render(ctx: Context, mgr: AppWidgetManager, id: Int) {
        val prefs = ctx.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        fun s(k: String, d: String = ""): String = prefs.getString(k, d) ?: d

        // ---- rentang waktu ----
        val period = s("w_period", "month")
        val cal = Calendar.getInstance().apply {
            firstDayOfWeek = Calendar.MONDAY
            set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
        }
        val periodLabel: String
        when (period) {
            "day" -> periodLabel = "Hari ini"
            "week" -> { cal.set(Calendar.DAY_OF_WEEK, Calendar.MONDAY); periodLabel = "Minggu ini" }
            else -> { cal.set(Calendar.DAY_OF_MONTH, 1); periodLabel = "Bulan ini" }
        }
        val from = cal.timeInMillis
        val end = (cal.clone() as Calendar).apply {
            when (period) {
                "day" -> add(Calendar.DAY_OF_MONTH, 1)
                "week" -> add(Calendar.WEEK_OF_YEAR, 1)
                else -> add(Calendar.MONTH, 1)
            }
        }.timeInMillis

        // ---- total pengeluaran langsung dari database Flutter ----
        var total = 0L
        val dbFile = ctx.getDatabasePath("finance.db")
        if (dbFile.exists()) {
            try {
                val db = SQLiteDatabase.openDatabase(dbFile.path, null, SQLiteDatabase.OPEN_READONLY)
                val args = mutableListOf(from.toString(), end.toString())
                var sql = "SELECT COALESCE(SUM(amount),0) FROM transactions " +
                    "WHERE type='expense' AND date>=? AND date<?"
                val cat = s("w_cat")
                if (cat.isNotEmpty()) { sql += " AND category_id=?"; args.add(cat) }
                val wallet = s("w_wallet")
                if (wallet.isNotEmpty()) { sql += " AND account_id=?"; args.add(wallet) }
                db.rawQuery(sql, args.toTypedArray()).use { c -> if (c.moveToFirst()) total = c.getLong(0) }
                db.close()
            } catch (_: Exception) {
            }
        }

        // ---- mode sadar diri ----
        val aware = s("w_aware") == "1"
        val limit = s("w_limit", "0").toLongOrNull() ?: 0L
        val over = aware && limit > 0 && total > limit
        var title = s("w_title")
        if (aware) {
            val l = s(if (over) "w_lbl_over" else "w_lbl_safe")
            if (l.isNotBlank()) title = l
        }
        if (title.isBlank()) title = SimpleDateFormat("EEEE", Locale("id", "ID")).format(Date())
        val imgPath = if (aware && over) s("w_img_over") else s("w_img_safe")

        // ---- ukuran & bentuk ----
        val shape = s("w_shape", "square")
        val dm = ctx.resources.displayMetrics
        val opts = mgr.getAppWidgetOptions(id)
        var w = (opts.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 160).coerceAtLeast(60) * dm.density).toInt()
        var h = (opts.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 160).coerceAtLeast(60) * dm.density).toInt()
        if (shape != "square") { val m = minOf(w, h); w = m; h = m }
        val scale = minOf(1f, 420f / maxOf(w, h))
        w = (w * scale).toInt().coerceAtLeast(1)
        h = (h * scale).toInt().coerceAtLeast(1)

        val bmp = buildBackground(shape, w, h, 28f * dm.density * scale, imgPath, over)

        // ---- tampilan ----
        val v = RemoteViews(ctx.packageName, R.layout.expense_widget)
        v.setImageViewBitmap(R.id.bg, bmp)
        v.setTextViewText(R.id.title, title)
        v.setTextViewText(R.id.period, "Pengeluaran $periodLabel")
        v.setTextViewText(R.id.amount, "Rp " + NumberFormat.getInstance(Locale("id", "ID")).format(total))
        v.setInt(
            R.id.content, "setGravity",
            if (shape == "square") Gravity.START or Gravity.CENTER_VERTICAL else Gravity.CENTER
        )

        val addIntent = HomeWidgetLaunchIntent.getActivity(ctx, MainActivity::class.java, Uri.parse("keuanganku://tambah"))
        val openIntent = HomeWidgetLaunchIntent.getActivity(ctx, MainActivity::class.java, Uri.parse("keuanganku://home"))
        v.setOnClickPendingIntent(R.id.btn_add, addIntent)
        v.setOnClickPendingIntent(R.id.root, openIntent)

        mgr.updateAppWidget(id, v)
    }

    private fun buildBackground(shape: String, w: Int, h: Int, radius: Float, imgPath: String, over: Boolean): Bitmap {
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val cv = Canvas(bmp)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)

        // 1) bentuk (jadi mask)
        paint.color = Color.BLACK
        cv.drawPath(shapePath(shape, w.toFloat(), h.toFloat(), radius), paint)

        // 2) isi di dalam bentuk saja
        paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_ATOP)
        val src = decode(imgPath, maxOf(w, h))
        if (src != null) {
            val sr = cropRect(src.width, src.height, w, h)
            cv.drawBitmap(src, sr, Rect(0, 0, w, h), paint)
            src.recycle()
            paint.color = Color.argb(50, 0, 0, 0) // gelapkan agar teks terbaca
            cv.drawRect(0f, 0f, w.toFloat(), h.toFloat(), paint)
        } else {
            val c1 = Color.parseColor(if (over) "#FF8FA3" else "#6CB6FF")
            val c2 = Color.parseColor(if (over) "#E5484D" else "#3D8BFD")
            paint.shader = LinearGradient(0f, 0f, w.toFloat(), h.toFloat(), c1, c2, Shader.TileMode.CLAMP)
            cv.drawRect(0f, 0f, w.toFloat(), h.toFloat(), paint)
        }
        return bmp
    }

    private fun shapePath(shape: String, w: Float, h: Float, r: Float): Path {
        val p = Path()
        when (shape) {
            "circle" -> p.addOval(RectF(0f, 0f, w, h), Path.Direction.CW)
            "cloud" -> {
                val circles = listOf(
                    Triple(.28f, .40f, .24f), Triple(.50f, .30f, .28f), Triple(.74f, .40f, .24f),
                    Triple(.30f, .70f, .22f), Triple(.52f, .72f, .24f), Triple(.72f, .70f, .22f)
                )
                for ((cx, cy, rr) in circles) p.addCircle(cx * w, cy * h, rr * w, Path.Direction.CW)
                p.addRect(.28f * w, .40f * h, .74f * w, .72f * h, Path.Direction.CW)
            }
            else -> p.addRoundRect(RectF(0f, 0f, w, h), r, r, Path.Direction.CW)
        }
        return p
    }

    private fun cropRect(sw: Int, sh: Int, dw: Int, dh: Int): Rect {
        val sRatio = sw.toFloat() / sh
        val dRatio = dw.toFloat() / dh
        return if (sRatio > dRatio) {
            val nw = (sh * dRatio).toInt()
            Rect((sw - nw) / 2, 0, (sw + nw) / 2, sh)
        } else {
            val nh = (sw / dRatio).toInt()
            Rect(0, (sh - nh) / 2, sw, (sh + nh) / 2)
        }
    }

    private fun decode(path: String, maxSide: Int): Bitmap? {
        if (path.isBlank() || !File(path).exists()) return null
        val o = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, o)
        var sample = 1
        while (o.outWidth / sample > maxSide * 2 || o.outHeight / sample > maxSide * 2) sample *= 2
        return BitmapFactory.decodeFile(path, BitmapFactory.Options().apply { inSampleSize = sample })
    }
}
