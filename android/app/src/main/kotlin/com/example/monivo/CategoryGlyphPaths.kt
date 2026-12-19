package com.example.monivo

// Path data for the category icons (the app's own drawn set, 24 × 24 grid,
// SVG path syntax), so the widget and shortcuts draw the same icon as the
// app. Generated with lib/core/category_icons/category_glyph_paths.dart;
// regenerate both together.

/** One path of an icon: a line, or a small filled dot; [tilt] turns it 45°. */
internal class GlyphPathPart(val fill: Boolean, val d: String, val tilt: Boolean = false)

internal object CategoryGlyphPaths {
    val outline: Map<String, List<GlyphPathPart>> = mapOf(
        "restaurant" to listOf(
            GlyphPathPart(false, "M7 3v5.5a2.5 2.5 0 0 0 5 0V3M9.5 3v18"),
            GlyphPathPart(false, "M17.5 21V3c-2.2 1.2-3.5 4.2-3.5 8.8h3.5"),
        ),
        "fastfood" to listOf(
            GlyphPathPart(false, "M8.28 3.7A20 20 0 0 1 20.3 15.72L3.68 20.32z"),
            GlyphPathPart(false, "M7.29 7.09A16 16 0 0 1 16.91 16.71"),
            GlyphPathPart(true, "M7.260000000000001 12.61a1.3 1.3 0 1 0 2.6 0a1.3 1.3 0 1 0 -2.6 0z"),
            GlyphPathPart(true, "M9.239999999999998 16.29a1.3 1.3 0 1 0 2.6 0a1.3 1.3 0 1 0 -2.6 0z"),
            GlyphPathPart(true, "M5.619999999999999 17.28a1.1 1.1 0 1 0 2.2 0a1.1 1.1 0 1 0 -2.2 0z"),
        ),
        "local_cafe" to listOf(
            GlyphPathPart(false, "M5 9h11v5a5 5 0 0 1-5 5h-1a5 5 0 0 1-5-5zM16 10.5h1.5a2.5 2.5 0 0 1 0 5H16"),
            GlyphPathPart(false, "M8.5 3.5V6M12.5 3.5V6M4 21.5h13"),
        ),
        "local_grocery_store" to listOf(
            GlyphPathPart(false, "M3.5 9.5h17l-1.9 10.1a1.5 1.5 0 0 1-1.5 1.2H6.9a1.5 1.5 0 0 1-1.5-1.2z"),
            GlyphPathPart(false, "M8 9.5l3-6M16 9.5l-3-6M9.5 13.5v3.5M14.5 13.5v3.5"),
        ),
        "shopping_cart" to listOf(
            GlyphPathPart(false, "M2.5 4h2.3l2.4 10.5h10.3L20 7H6.1"),
            GlyphPathPart(false, "M7.5 19a1.5 1.5 0 1 0 3 0a1.5 1.5 0 1 0 -3 0z"),
            GlyphPathPart(false, "M15 19a1.5 1.5 0 1 0 3 0a1.5 1.5 0 1 0 -3 0z"),
        ),
        "shopping_bag" to listOf(
            GlyphPathPart(false, "M5 8h14l-1 11.9a1 1 0 0 1-1 .9H7a1 1 0 0 1-1-.9z"),
            GlyphPathPart(false, "M9 11V6.5a3 3 0 0 1 6 0V11"),
        ),
        "checkroom" to listOf(
            GlyphPathPart(false, "M8.5 3.5L3.5 6.3l1.9 4.2 2.3-1V20.5h8.6V9.5l2.3 1 1.9-4.2-5-2.8a3.5 3.5 0 0 1-7 0z"),
        ),
        "local_gas_station" to listOf(
            GlyphPathPart(false, "M3.5 21h12M5 21V5a2 2 0 0 1 2-2h5a2 2 0 0 1 2 2v16M5 10.5h9"),
            GlyphPathPart(false, "M14 8.5h1.5a2 2 0 0 1 2 2V16a1.5 1.5 0 0 0 3 0V8.5L18 6"),
        ),
        "directions_car" to listOf(
            GlyphPathPart(false, "M4.5 17v-4.5L6.8 7a2 2 0 0 1 1.8-1.2h6.8A2 2 0 0 1 17.2 7l2.3 5.5V17zM4.5 12.5h15M7 17v2.5M17 17v2.5"),
            GlyphPathPart(false, "M8 14.8h.01M16 14.8h.01"),
        ),
        "directions_bus" to listOf(
            GlyphPathPart(false, "M6 3.5h12a2 2 0 0 1 2 2V17H4V5.5a2 2 0 0 1 2-2zM4 11h16M7.5 17v3M16.5 17v3"),
            GlyphPathPart(false, "M7.5 14h.01M16.5 14h.01"),
        ),
        "train" to listOf(
            GlyphPathPart(false, "M2.5 5.5h13A6 6 0 0 1 21.5 11.5V16h-19z"),
            GlyphPathPart(false, "M2.5 10.5h18.6M7.5 5.5v5M12.5 5.5v5"),
            GlyphPathPart(false, "M5.7 18a1.3 1.3 0 1 0 2.6 0a1.3 1.3 0 1 0 -2.6 0z"),
            GlyphPathPart(false, "M15.2 18a1.3 1.3 0 1 0 2.6 0a1.3 1.3 0 1 0 -2.6 0z"),
            GlyphPathPart(false, "M1.5 21h21"),
        ),
        "flight" to listOf(
            GlyphPathPart(false, "M12 3c-.8 0-1.5.7-1.5 1.5V10L3 14.5v2l7.5-2.2V19L8 20.5V22l4-1 4 1v-1.5L13.5 19v-4.7l7.5 2.2v-2L13.5 10V4.5C13.5 3.7 12.8 3 12 3z"),
        ),
        "hotel" to listOf(
            GlyphPathPart(false, "M3 5.5v15M3 15h18v5.5M21 15v-3a3 3 0 0 0-3-3h-7.5v6"),
            GlyphPathPart(false, "M5 11.2a1.8 1.8 0 1 0 3.6 0a1.8 1.8 0 1 0 -3.6 0z"),
        ),
        "home" to listOf(
            GlyphPathPart(false, "M3.5 11L12 3.8l8.5 7.2M5.5 9.5V20h13V9.5"),
            GlyphPathPart(false, "M10 20v-4a2 2 0 0 1 4 0v4"),
        ),
        "electric_bolt" to listOf(
            GlyphPathPart(false, "M13.5 3L5.5 13.5h6L10.5 21l8-10.5h-6z"),
        ),
        "water_drop" to listOf(
            GlyphPathPart(false, "M12 3.5s6.5 6.6 6.5 11a6.5 6.5 0 0 1-13 0c0-4.4 6.5-11 6.5-11z"),
        ),
        "wifi" to listOf(
            GlyphPathPart(false, "M3 9.5a13 13 0 0 1 18 0M6 13a8.5 8.5 0 0 1 12 0M9 16.5a4 4 0 0 1 6 0"),
            GlyphPathPart(false, "M12 20h.01"),
        ),
        "phone_android" to listOf(
            GlyphPathPart(false, "M8 3h8a1.5 1.5 0 0 1 1.5 1.5v15A1.5 1.5 0 0 1 16 21H8a1.5 1.5 0 0 1-1.5-1.5v-15A1.5 1.5 0 0 1 8 3z"),
            GlyphPathPart(false, "M11 18h2"),
        ),
        "laptop" to listOf(
            GlyphPathPart(false, "M5 5.5h14v10H5zM2.5 19h19"),
        ),
        "subscriptions" to listOf(
            GlyphPathPart(false, "M5 4h14a2 2 0 0 1 2 2v9.5a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2z"),
            GlyphPathPart(false, "M12 17.5v3.5M8.5 21h7"),
            GlyphPathPart(false, "M10.3 8.2v5.6l4.6-2.8z"),
        ),
        "movie" to listOf(
            GlyphPathPart(false, "M3.5 6h17v3.8a2.2 2.2 0 0 0 0 4.4V18h-17v-3.8a2.2 2.2 0 0 0 0-4.4z"),
            GlyphPathPart(false, "M14.5 7.6v1.3M14.5 11.35v1.3M14.5 15.1v1.3"),
        ),
        "music_note" to listOf(
            GlyphPathPart(false, "M9 18V5.5l10-2V16"),
            GlyphPathPart(false, "M9 18a2.5 2.5 0 1 1-5 0 2.5 2.5 0 0 1 5 0zM19 16a2.5 2.5 0 1 1-5 0 2.5 2.5 0 0 1 5 0z"),
        ),
        "sports_esports" to listOf(
            GlyphPathPart(false, "M7 8h10a4.5 4.5 0 0 1 4.3 5.8l-1 3.4a2.3 2.3 0 0 1-3.9.9L14.5 16h-5l-1.9 2.1a2.3 2.3 0 0 1-3.9-.9l-1-3.4A4.5 4.5 0 0 1 7 8z"),
            GlyphPathPart(false, "M7.5 10.8v3.4M5.8 12.5h3.4M15.5 11.5h.01M17.5 13.5h.01"),
        ),
        "fitness_center" to listOf(
            GlyphPathPart(false, "M6.5 6.5v11M17.5 6.5v11M3.5 9.5v5M20.5 9.5v5M6.5 12h11"),
        ),
        "spa" to listOf(
            GlyphPathPart(false, "M12 20.5c-2.8-2-4-5-4-8.2S9.5 6.5 12 4c2.5 2.5 4 5 4 8.3s-1.2 6.2-4 8.2z"),
            GlyphPathPart(false, "M12 20.5c-4.4 0-8.5-2.6-8.5-8 2.4 0 4.3.8 5.7 2M12 20.5c4.4 0 8.5-2.6 8.5-8-2.4 0-4.3.8-5.7 2"),
        ),
        "favorite" to listOf(
            GlyphPathPart(false, "M12 20s-8-4.6-8-10.4A4.4 4.4 0 0 1 12 7.2a4.4 4.4 0 0 1 8 2.4C20 15.4 12 20 12 20z"),
            GlyphPathPart(false, "M7.5 12.5h2l1.5-2.5 2 4.5 1.5-2h2"),
        ),
        "local_hospital" to listOf(
            GlyphPathPart(false, "M6 3.5h12a2.5 2.5 0 0 1 2.5 2.5v12a2.5 2.5 0 0 1-2.5 2.5H6A2.5 2.5 0 0 1 3.5 18V6A2.5 2.5 0 0 1 6 3.5z"),
            GlyphPathPart(false, "M12 8v8M8 12h8"),
        ),
        "medication" to listOf(
            GlyphPathPart(false, "M12 3a4 4 0 0 1 4 4v10a4 4 0 0 1-8 0V7a4 4 0 0 1 4-4zM8 12h8", tilt = true),
        ),
        "school" to listOf(
            GlyphPathPart(false, "M3 5.5c3-1 6-.8 9 1.2 3-2 6-2.2 9-1.2V19c-3-1-6-.8-9 1.2-3-2-6-2.2-9-1.2z"),
            GlyphPathPart(false, "M12 6.7v13.5"),
        ),
        "child_care" to listOf(
            GlyphPathPart(false, "M4.5 13a7.5 7.5 0 1 0 15 0a7.5 7.5 0 1 0 -15 0z"),
            GlyphPathPart(false, "M9.5 16a3.2 3.2 0 0 0 5 0M12 5.5c0-1.5 1-2.3 2.2-2"),
            GlyphPathPart(false, "M9.3 12h.01M14.7 12h.01"),
        ),
        "pets" to listOf(
            GlyphPathPart(false, "M12 12.5c-3 0-5.5 3.2-5.5 5.3 0 1.6 1.4 2.2 2.8 2.2 1 0 1.8-.5 2.7-.5s1.7.5 2.7.5c1.4 0 2.8-.6 2.8-2.2 0-2.1-2.5-5.3-5.5-5.3z"),
            GlyphPathPart(true, "M3.4 10a1.9 1.9 0 1 0 3.8 0a1.9 1.9 0 1 0 -3.8 0z"),
            GlyphPathPart(true, "M7.4 5.8a1.9 1.9 0 1 0 3.8 0a1.9 1.9 0 1 0 -3.8 0z"),
            GlyphPathPart(true, "M12.799999999999999 5.8a1.9 1.9 0 1 0 3.8 0a1.9 1.9 0 1 0 -3.8 0z"),
            GlyphPathPart(true, "M16.8 10a1.9 1.9 0 1 0 3.8 0a1.9 1.9 0 1 0 -3.8 0z"),
        ),
        "card_giftcard" to listOf(
            GlyphPathPart(false, "M4 10h16v10H4zM3 7h18v3H3zM12 7v13"),
            GlyphPathPart(false, "M12 7c-1-3-5-4-5-1.5S10 7 12 7c2 0 5 1 5-1.5S13 4 12 7"),
        ),
        "celebration" to listOf(
            GlyphPathPart(false, "M3.5 20.5l4.3-11.8 7.5 7.5z"),
            GlyphPathPart(false, "M13.5 3.5c.2 2 1.2 3.2 3 3.5M15 10c1.8-1.2 3.8-1.3 5.5-.4M10.5 7.5c.3-1.6-.2-2.8-1.3-4"),
            GlyphPathPart(false, "M18.5 3.5h.01M20.5 13.5h.01"),
        ),
        "volunteer_activism" to listOf(
            GlyphPathPart(false, "M16 11.5s-4-2.3-4-5.2a2.2 2.2 0 0 1 4-1.3 2.2 2.2 0 0 1 4 1.3c0 2.9-4 5.2-4 5.2z"),
            GlyphPathPart(false, "M2.5 14.5h3.5l4 1.5h3.5a1.5 1.5 0 0 1 0 3H10M6 14.5v6M13.5 19l5.2-1.9a1.6 1.6 0 0 1 1.6 2.7l-6.8 2.7H6"),
        ),
        "construction" to listOf(
            GlyphPathPart(false, "M14.5 6.5a4 4 0 0 0-5.3 5.3L4 17l3 3 5.2-5.2a4 4 0 0 0 5.3-5.3L15 12l-3-3z"),
        ),
        "cleaning_services" to listOf(
            GlyphPathPart(false, "M15.5 3l-4 8.5"),
            GlyphPathPart(false, "M6.5 11.5h9.5l1.5 9h-12.5z"),
            GlyphPathPart(false, "M9 15.5l-.6 5M12.5 15.5v5"),
        ),
        "payments" to listOf(
            GlyphPathPart(false, "M20 12a8 8 0 1 1-2.35-5.65"),
            GlyphPathPart(false, "M20.2 3.8v3.7h-3.7"),
            GlyphPathPart(false, "M8.6 12a3.4 3.4 0 1 0 6.8 0a3.4 3.4 0 1 0 -6.8 0z"),
        ),
        "receipt_long" to listOf(
            GlyphPathPart(false, "M6 3h12v18l-2-1.4-2 1.4-2-1.4-2 1.4-2-1.4L6 21z"),
            GlyphPathPart(false, "M9 8h6M9 12h6M9 16h3"),
        ),
        "account_balance_wallet" to listOf(
            GlyphPathPart(false, "M3.5 8.5a2 2 0 0 1 2-2h13a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2h-13a2 2 0 0 1-2-2z"),
            GlyphPathPart(false, "M6 6.5l9-3v3"),
            GlyphPathPart(false, "M13.5 11.5h4M15.5 9.5v4M13.5 16h4"),
        ),
        "savings" to listOf(
            GlyphPathPart(false, "M8 3.5h8v3H8zM7 6.5h10v12a2 2 0 0 1-2 2H9a2 2 0 0 1-2-2z"),
            GlyphPathPart(false, "M9.4 13.5a2.6 2.6 0 1 0 5.2 0a2.6 2.6 0 1 0 -5.2 0z"),
        ),
        "work" to listOf(
            GlyphPathPart(false, "M3.5 8h17v11.5h-17zM9 8V5.5A1.5 1.5 0 0 1 10.5 4h3A1.5 1.5 0 0 1 15 5.5V8M3.5 13h17"),
        ),
        "help_outline" to listOf(
            GlyphPathPart(false, "M3.5 13.5l2.6-8.2a1.5 1.5 0 0 1 1.4-1h9a1.5 1.5 0 0 1 1.4 1l2.6 8.2V19a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3.5 19z"),
            GlyphPathPart(false, "M3.5 13.5h5l1.5 2.5h4l1.5-2.5h5"),
        ),
        "category" to listOf(
            GlyphPathPart(false, "M4 4h6.5v6.5H4zM13.5 13.5H20V20h-6.5z"),
            GlyphPathPart(false, "M13.5 7.25a3.25 3.25 0 1 0 6.5 0a3.25 3.25 0 1 0 -6.5 0z"),
            GlyphPathPart(false, "M7.25 13.5l3.5 6.5h-7z"),
        ),
        "route" to listOf(
            GlyphPathPart(false, "M3 18.5a2.5 2.5 0 1 0 5 0a2.5 2.5 0 1 0 -5 0z"),
            GlyphPathPart(false, "M8 18.5h6a3 3 0 0 0 3-3V14"),
            GlyphPathPart(false, "M17 14s-4.5-4-4.5-7.3a4.5 4.5 0 0 1 9 0C21.5 10 17 14 17 14z"),
            GlyphPathPart(true, "M15.5 6.8a1.5 1.5 0 1 0 3 0a1.5 1.5 0 1 0 -3 0z"),
        ),
        "auto_rickshaw" to listOf(
            GlyphPathPart(false, "M3 15.5V9.5a6.5 6.5 0 0 1 6.5-6.5h5.7l2.3 6.5 3.5 4.2v1.8"),
            GlyphPathPart(false, "M5.5 15.5V11a3 3 0 0 1 3-3H12v7.5M12 15.5h4.5"),
            GlyphPathPart(false, "M4.5 17.5a2 2 0 1 0 4 0a2 2 0 1 0 -4 0z"),
            GlyphPathPart(false, "M8.05 16.24A2 2 0 1 1 8.05 18.76"),
            GlyphPathPart(false, "M16.5 17.5a2 2 0 1 0 4 0a2 2 0 1 0 -4 0z"),
        ),
    )
}

/**
 * Draws a category's outline as the app does (CategoryIcon in Dart): one
 * ink, round caps and joins, the line's weight held by size (1.5 dp at 16,
 * 2 from 20 to 32, 3 from 48). Paths are read once and kept.
 */
internal object CategoryGlyphPainter {
    private val parsed = HashMap<String, List<Pair<android.graphics.Path, Boolean>>>()

    fun has(key: String?): Boolean = key != null && CategoryGlyphPaths.outline.containsKey(key)

    /** The line's weight in dp at [sizeDp] dp. */
    fun strokeDp(sizeDp: Float): Float = when {
        sizeDp <= 16f -> 1.5f
        sizeDp <= 18f -> 1.75f
        sizeDp >= 48f -> 3f
        else -> 2f
    }

    @Synchronized
    private fun paths(key: String): List<Pair<android.graphics.Path, Boolean>>? {
        parsed[key]?.let { return it }
        val parts = CategoryGlyphPaths.outline[key] ?: return null
        val tilt = android.graphics.Matrix().apply { setRotate(45f, 12f, 12f) }
        val built = parts.map { part ->
            val path = androidx.core.graphics.PathParser.createPathFromPathData(part.d)
            if (part.tilt) path.transform(tilt)
            path to part.fill
        }
        parsed[key] = built
        return built
    }

    /**
     * Draws [key] in [color], [sizePx] square, with its top left at
     * ([left], [top]); [density] turns dp into px. False when the set has
     * no such key.
     */
    fun draw(
        canvas: android.graphics.Canvas,
        key: String?,
        left: Float,
        top: Float,
        sizePx: Float,
        density: Float,
        color: Int,
    ): Boolean {
        if (key == null) return false
        val list = paths(key) ?: return false
        val scale = sizePx / 24f
        val line = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply {
            style = android.graphics.Paint.Style.STROKE
            strokeCap = android.graphics.Paint.Cap.ROUND
            strokeJoin = android.graphics.Paint.Join.ROUND
            strokeWidth = strokeDp(sizePx / density) * density / scale
            this.color = color
        }
        val fill = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply {
            style = android.graphics.Paint.Style.FILL
            this.color = color
        }
        canvas.save()
        canvas.translate(left, top)
        canvas.scale(scale, scale)
        for ((path, isFill) in list) canvas.drawPath(path, if (isFill) fill else line)
        canvas.restore()
        return true
    }
}
