package io.github.pini236.skiapp.game

import androidx.annotation.DrawableRes
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.em
import androidx.compose.ui.unit.sp
import io.github.pini236.skiapp.redesign.ArtPic
import io.github.pini236.skiapp.redesign.Enamel
import io.github.pini236.skiapp.redesign.enamel
import io.github.pini236.skiapp.ui.Ski

/*
 * The chrome every game shares (design/enamel): its name beside its pin, the saffron button, the clear second button, the light plate.
 * The worlds under it stay each game's own.
 */

/** Over a game's world: petrol that is clear at the top and closes toward the words. */
internal val GameShade = Brush.verticalGradient(0f to Color(0x5907272D), .5f to Color(0xDB07272D), 1f to Color(0xF207272D))

/** A game's name, and its pin at the row's end. */
@Composable
internal fun GameTitle(text: String, @DrawableRes pin: Int, color: Color) {
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        androidx.compose.material3.Text(text, Modifier.weight(1f), style = Ski.type.title.copy(fontSize = (44 * Ski.type.displayScale).sp, lineHeight = 1.em), color = color)
        ArtPic(pin, Modifier.fillMaxWidth(.34f).heightIn(max = 124.dp))
    }
}

/** The one main action of a game's page, larger than the app's own. */
@Composable
internal fun GameGo(text: String, modifier: Modifier = Modifier, onClick: () -> Unit) {
    val src = remember { MutableInteractionSource() }
    val down by src.collectIsPressedAsState()
    val shape = RoundedCornerShape(18.dp)
    Box(modifier.fillMaxWidth().heightIn(min = 63.dp).drawBehind {
        val foot = 4.dp.toPx(); val r = CornerRadius(18.dp.toPx()); val rim = 2.5.dp.toPx(); val y = if (down) foot else 0f
        val face = Size(size.width, size.height - foot)
        drawRoundRect(Enamel.SAFFRON_FOOT, Offset(0f, foot), face, r)
        drawRoundRect(Enamel.SAFFRON, Offset(0f, y), face, r)
        drawRoundRect(Enamel.SAFFRON_RIM, Offset(rim / 2, y + rim / 2), Size(face.width - rim, face.height - rim), CornerRadius(r.x - rim / 2), style = androidx.compose.ui.graphics.drawscope.Stroke(rim))
    }.clip(shape).semantics { role = Role.Button }.clickable(src, null, onClick = onClick).padding(start = 16.dp, end = 16.dp, top = 8.dp, bottom = 12.dp)
        .graphicsLayer { translationY = if (down) 4.dp.toPx() else 0f }, contentAlignment = Alignment.Center) {
        androidx.compose.material3.Text(text, style = Ski.type.title.copy(fontSize = (26 * Ski.type.displayScale).sp, lineHeight = 1.1.em), color = Enamel.INK, textAlign = TextAlign.Center)
    }
}

/** A clear button with a two-point line, in [color]. */
@Composable
internal fun GameSecond(text: String, modifier: Modifier, color: Color = Color.White, onClick: () -> Unit) {
    val shape = RoundedCornerShape(16.dp)
    Box(modifier.heightIn(min = 52.dp).clip(shape).border(2.dp, color.copy(alpha = .55f), shape).clickable(role = Role.Button, onClick = onClick).padding(horizontal = 10.dp, vertical = 8.dp),
        contentAlignment = Alignment.Center) {
        androidx.compose.material3.Text(text, style = Ski.type.bodyBold, color = color, textAlign = TextAlign.Center)
    }
}

/** How to play: a petrol plate, the word in saffron over its line. */
@Composable
internal fun GameHow(title: String, text: String, modifier: Modifier) {
    Column(modifier.enamel(Enamel.DEEP, RoundedCornerShape(16.dp), rays = false).padding(horizontal = 11.dp, vertical = 11.dp)) {
        androidx.compose.material3.Text(title, style = Ski.type.title.copy(fontSize = (18 * Ski.type.displayScale).sp, lineHeight = 1.1.em), color = Enamel.SAFFRON)
        androidx.compose.material3.Text(text, Modifier.padding(top = 2.dp), style = Ski.type.small.copy(fontSize = 13.sp, lineHeight = 1.3.em), color = Color.White)
    }
}

/** The result: a light plate with a wire. */
@Composable
internal fun GamePlate(content: @Composable ColumnScope.() -> Unit) {
    val shape = RoundedCornerShape(22.dp)
    Column(Modifier.fillMaxWidth().clip(shape).background(Color.White).border(2.dp, Enamel.WIRE, shape).padding(18.dp), verticalArrangement = Arrangement.spacedBy(8.dp), content = content)
}

/** A dark reading over the play (time, speed, score). */
internal fun Modifier.gameRead(color: Color = Enamel.PETROL) = this.enamel(color, RoundedCornerShape(14.dp), rays = false)

/** The tile's picture that rides on the rising cloth: the game's pin on plum enamel, as on the games page. */
@Composable
internal fun GameRiseArt(@DrawableRes pin: Int, modifier: Modifier) =
    Box(modifier.background(Enamel.PLUM), contentAlignment = Alignment.Center) { ArtPic(pin, Modifier.padding(14.dp)) }
