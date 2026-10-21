// Generated from spec/marks.json by `node spec/marks.ts`: edit that file, not this one.

package com.morphscreen.ui

import androidx.compose.ui.geometry.Offset

/** The marks components morph between, as polylines on a 24-unit grid (Mark draws and morphs them). */
internal object Marks {
    val check: List<List<Offset>> = listOf(listOf(Offset(5f, 12.5f), Offset(7.25f, 14.75f), Offset(9.5f, 17f)), listOf(Offset(9.5f, 17f), Offset(14.25f, 12.25f), Offset(19f, 7.5f)))
    val cross: List<List<Offset>> = listOf(listOf(Offset(6.5f, 6.5f), Offset(12f, 12f), Offset(17.5f, 17.5f)), listOf(Offset(17.5f, 6.5f), Offset(12f, 12f), Offset(6.5f, 17.5f)))
    val plus: List<List<Offset>> = listOf(listOf(Offset(12f, 5f), Offset(12f, 12f), Offset(12f, 19f)), listOf(Offset(5f, 12f), Offset(12f, 12f), Offset(19f, 12f)))
    val minus: List<List<Offset>> = listOf(listOf(Offset(12f, 12f), Offset(12f, 12f), Offset(12f, 12f)), listOf(Offset(5f, 12f), Offset(12f, 12f), Offset(19f, 12f)))
    val sheet: List<List<Offset>> = listOf(listOf(Offset(9f, 9f), Offset(19f, 9f), Offset(19f, 19f)), listOf(Offset(19f, 19f), Offset(9f, 19f), Offset(9f, 9f)))
    val arc: List<List<Offset>> = listOf(listOf(Offset(12f, 4f), Offset(17.7f, 6.3f), Offset(20f, 12f)), listOf(Offset(20f, 12f), Offset(17.7f, 17.7f), Offset(12f, 20f)))
    /** Filled: their lines close. */
    val play: List<List<Offset>> = listOf(listOf(Offset(8f, 5.5f), Offset(12.5f, 8.3f), Offset(12.5f, 15.7f), Offset(8f, 18.5f)), listOf(Offset(12.5f, 8.3f), Offset(18.5f, 12f), Offset(18.5f, 12f), Offset(12.5f, 15.7f)))
    val pause: List<List<Offset>> = listOf(listOf(Offset(7f, 5.5f), Offset(10.5f, 5.5f), Offset(10.5f, 18.5f), Offset(7f, 18.5f)), listOf(Offset(13.5f, 5.5f), Offset(17f, 5.5f), Offset(17f, 18.5f), Offset(13.5f, 18.5f)))
}
