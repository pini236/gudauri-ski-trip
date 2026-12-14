package io.github.pini236.skiapp.redesign

import android.content.Context
import android.graphics.SurfaceTexture
import android.opengl.GLSurfaceView
import android.view.TextureView
import javax.microedition.khronos.egl.EGL10
import javax.microedition.khronos.egl.EGL11
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.egl.EGLContext
import javax.microedition.khronos.egl.EGLDisplay
import javax.microedition.khronos.egl.EGLSurface

/**
 * The live model's GL surface as a [TextureView], with the part of [GLSurfaceView]'s interface the live model uses (L-6,
 * fix 2, 13.12.2026). Why: a SurfaceView's buffer reaches the screen on its own, apart from the window's frame, so the
 * marks drawn over the model (food pins, station marks, names, flags; Compose) and the mountain under them were shown on
 * different frames while the map moved, and swam against each other (Pini's drag screenshots: up to about 40 px). A
 * TextureView's picture is part of the window's frame. [awaitDrawn] then makes that frame the one the marks were placed
 * for: the window waits, before it is drawn, until every frame asked for so far is drawn here (a few ms, bounded).
 *
 * One GL thread renders on request only (RENDERMODE_WHEN_DIRTY); queued events run on it with the context current. As
 * GLSurfaceView: the thread ends when the view leaves the window and starts again when it comes back (a new context, so
 * [GLSurfaceView.Renderer.onSurfaceCreated] again); with [preserveEGLContextOnPause] false a pause lets the context go.
 */
internal open class GLTextureView(context: Context) : TextureView(context), TextureView.SurfaceTextureListener {
    private var renderer: GLSurfaceView.Renderer? = null
    private var chooser: GLSurfaceView.EGLConfigChooser? = null
    private var version = 2
    var preserveEGLContextOnPause = false
    /** only RENDERMODE_WHEN_DIRTY is supported (the live model's); kept for the same calls as GLSurfaceView */
    var renderMode = GLSurfaceView.RENDERMODE_WHEN_DIRTY

    private val lock = Object()
    private var thread: GLThread? = null
    private var st: SurfaceTexture? = null
    private var sw = 0; private var sh = 0
    private var paused = false
    /** pauses asked for (under [lock]): each one lets the surface (and the context) go, even if a resume came first */
    private var pauses = 0
    /** frames asked for, and the last of them drawn (under [lock]) */
    private var wanted = 0L; private var done = 0L

    init { surfaceTextureListener = this; isOpaque = true }

    fun setEGLContextClientVersion(v: Int) { version = v }
    fun setEGLConfigChooser(c: GLSurfaceView.EGLConfigChooser) { chooser = c }
    fun setRenderer(r: GLSurfaceView.Renderer) { check(renderer == null) { "renderer already set" }; renderer = r; start() }

    open fun requestRender() { synchronized(lock) { wanted++; lock.notifyAll() } }
    fun queueEvent(r: Runnable) { synchronized(lock) { (thread ?: return).events += r; lock.notifyAll() } }
    /** the GL thread lets the surface go on its own; the UI thread never waits for it (a slow frame would block the screen) */
    open fun onPause() {
        synchronized(lock) { paused = true; pauses++; lock.notifyAll() }
        // a frame waiting to be handed over is let go at once (its window frame may never come in the background)
        gate.lock(); try { hold = false; gateFree.signalAll() } finally { gate.unlock() }
    }
    open fun onResume() { synchronized(lock) { paused = false; wanted++; lock.notifyAll() } }
    /**
     * Waits (at most [ms]) until every frame asked for so far is drawn and handed to the window, so the window's frame now
     * shows it. Returns at once when nothing is asked for, or when this view cannot draw (no surface, paused, no thread).
     */
    fun awaitDrawn(ms: Long): Boolean {
        val end = System.nanoTime() + ms * 1_000_000
        synchronized(lock) {
            while (done < wanted) {
                if (thread == null || st == null || paused || sw == 0) return false
                val left = (end - System.nanoTime()) / 1_000_000
                if (left <= 0) return false
                lock.wait(left)
            }
        }
        return true
    }

    private val gate = java.util.concurrent.locks.ReentrantLock()
    private val gateFree = gate.newCondition()
    private var hold = false
    /**
     * UI thread: no frame of the model is handed to the window until this window frame is drawn (released by a message,
     * which runs after the frame). So the frame the TextureView takes in this window frame is known when the marks are
     * placed. Skipped if the GL thread is handing one over right now (a rare, short race).
     */
    fun holdSwaps() {
        if (!gate.tryLock(3, java.util.concurrent.TimeUnit.MILLISECONDS)) return
        try {
            if (!hold) { hold = true; post { gate.lock(); try { hold = false; gateFree.signalAll() } finally { gate.unlock() } } }
        } finally { gate.unlock() }
    }

    /** on the GL thread, right after a frame is handed to the window */
    protected open fun onFrameSwapped() {}

    private fun start() { if (renderer != null && thread == null && isAttachedToWindow) thread = GLThread().also { it.start() } }

    override fun onAttachedToWindow() { super.onAttachedToWindow(); start() }
    override fun onDetachedFromWindow() {
        val t = synchronized(lock) { thread?.also { it.exit = true; lock.notifyAll() } }
        t?.join(2000)
        synchronized(lock) { thread = null }
        super.onDetachedFromWindow()
    }

    override fun onSurfaceTextureAvailable(surface: SurfaceTexture, width: Int, height: Int) {
        synchronized(lock) { st = surface; sw = width; sh = height; thread?.sized = true; wanted++; lock.notifyAll() }
    }
    override fun onSurfaceTextureSizeChanged(surface: SurfaceTexture, width: Int, height: Int) {
        synchronized(lock) { sw = width; sh = height; thread?.sized = true; wanted++; lock.notifyAll() }
    }
    override fun onSurfaceTextureDestroyed(surface: SurfaceTexture): Boolean {
        // without waiting on the UI thread: the GL thread lets its surface go and then releases the texture ([dropSurface])
        synchronized(lock) {
            st = null; lock.notifyAll()
            val t = thread
            if (t == null || !t.hasSurface) return true
            t.releaseLater = surface
            return false
        }
    }
    override fun onSurfaceTextureUpdated(surface: SurfaceTexture) {}


    private inner class GLThread : Thread("GLTextureView") {
        val events = ArrayList<Runnable>()
        @Volatile var exit = false
        /** the size changed since the last frame (under [lock]) */
        var sized = false
        /** the pauses this thread has acted on */
        var seenPauses = 0
        /** a texture the view gave up while this thread still drew on it: released once the surface is let go */
        var releaseLater: SurfaceTexture? = null
        /** a window surface exists on this thread (read under [lock]) */
        @Volatile var hasSurface = false
        private val egl = EGLContext.getEGL() as EGL10
        private var display: EGLDisplay = EGL10.EGL_NO_DISPLAY
        private var config: EGLConfig? = null
        private var ctx: EGLContext = EGL10.EGL_NO_CONTEXT
        private var pbuf: EGLSurface = EGL10.EGL_NO_SURFACE
        private var win: EGLSurface = EGL10.EGL_NO_SURFACE
        private var winOf: SurfaceTexture? = null
        private var fresh = false

        override fun run() {
            try { loop() } catch (e: InterruptedException) { Unit } finally { synchronized(lock) { dropSurface(); dropContext(); lock.notifyAll() }; if (display != EGL10.EGL_NO_DISPLAY) egl.eglTerminate(display) }
        }

        private fun loop() {
            display = egl.eglGetDisplay(EGL10.EGL_DEFAULT_DISPLAY)
            egl.eglInitialize(display, IntArray(2))
            config = chooser?.chooseConfig(egl, display) ?: run {
                val n = IntArray(1); val out = arrayOfNulls<EGLConfig>(1)
                egl.eglChooseConfig(display, intArrayOf(EGL10.EGL_RED_SIZE, 8, EGL10.EGL_GREEN_SIZE, 8, EGL10.EGL_BLUE_SIZE, 8, EGL10.EGL_DEPTH_SIZE, 16, EGL10.EGL_RENDERABLE_TYPE, 4, EGL10.EGL_NONE), out, 1, n); out[0]
            }
            while (true) {
                var ev: Runnable? = null; var draw = false; var w = 0; var h = 0; var size = false; var target = 0L
                synchronized(lock) {
                    while (true) {
                        if (events.isNotEmpty()) { ev = events.removeAt(0); break }
                        if (exit) return
                        if (paused || pauses != seenPauses) { seenPauses = pauses; dropSurface(); if (!preserveEGLContextOnPause) dropContext(); lock.notifyAll() }
                        if (st == null && hasSurface) { dropSurface(); lock.notifyAll() }
                        if (!paused && st != null && sw > 0 && sh > 0 && done < wanted) {
                            draw = true; w = sw; h = sh; size = sized; sized = false; target = wanted; break
                        }
                        lock.wait()
                    }
                }
                ev?.let { e -> ensureContext(true); runCatching { e.run() } }
                if (!draw) continue
                if (!ensureContext(false) || !ensureSurface()) { synchronized(lock) { done = target; lock.notifyAll() }; continue }
                val r = renderer ?: continue
                if (fresh) { fresh = false; r.onSurfaceCreated(null, config); size = true }
                if (size) r.onSurfaceChanged(null, w, h)
                r.onDrawFrame(null)
                // a frame is not handed over while the window draws a frame whose marks took the shown pose ([holdSwaps])
                gate.lock()
                val swapped = try {
                    var left = 50_000_000L
                    while (hold && left > 0) left = gateFree.awaitNanos(left)
                    // the window let the surface go (or paused) while this frame was drawn: it is not handed over
                    if (synchronized(lock) { st !== winOf || paused }) null
                    else egl.eglSwapBuffers(display, win).also { if (it) onFrameSwapped() }
                } finally { gate.unlock() }
                if (swapped == null) { synchronized(lock) { done = maxOf(done, target); lock.notifyAll() }; continue }
                if (!swapped) {
                    // the context went (EGL_CONTEXT_LOST) or the surface is bad: start both again on the next frame
                    val e = egl.eglGetError()
                    synchronized(lock) { dropSurface(); if (e == EGL11.EGL_CONTEXT_LOST) dropContext(); wanted++ }
                }
                synchronized(lock) { done = maxOf(done, target); lock.notifyAll() }
            }
        }

        /** a context; [current]: made current on the window surface if there is one, else on a 1x1 pbuffer */
        private fun ensureContext(current: Boolean): Boolean {
            if (ctx == EGL10.EGL_NO_CONTEXT) {
                val c = config ?: return false
                ctx = egl.eglCreateContext(display, c, EGL10.EGL_NO_CONTEXT, intArrayOf(0x3098 /* EGL_CONTEXT_CLIENT_VERSION */, version, EGL10.EGL_NONE))
                if (ctx == null || ctx == EGL10.EGL_NO_CONTEXT) { ctx = EGL10.EGL_NO_CONTEXT; return false }
                pbuf = egl.eglCreatePbufferSurface(display, c, intArrayOf(EGL10.EGL_WIDTH, 1, EGL10.EGL_HEIGHT, 1, EGL10.EGL_NONE)) ?: EGL10.EGL_NO_SURFACE
                fresh = true
            }
            if (!current) return true
            val s = if (win != EGL10.EGL_NO_SURFACE) win else pbuf
            return egl.eglMakeCurrent(display, s, s, ctx)
        }

        private fun ensureSurface(): Boolean {
            val want = synchronized(lock) { st } ?: return false
            if (win != EGL10.EGL_NO_SURFACE && winOf === want) return egl.eglGetCurrentSurface(EGL10.EGL_DRAW) == win || egl.eglMakeCurrent(display, win, win, ctx)
            synchronized(lock) { dropSurface() }
            win = egl.eglCreateWindowSurface(display, config, want, null) ?: EGL10.EGL_NO_SURFACE
            if (win == EGL10.EGL_NO_SURFACE) return false
            winOf = want; synchronized(lock) { hasSurface = true; sized = true }
            return egl.eglMakeCurrent(display, win, win, ctx)
        }

        /** under [lock] */
        private fun dropSurface() {
            if (win != EGL10.EGL_NO_SURFACE) {
                egl.eglMakeCurrent(display, pbuf, pbuf, if (pbuf != EGL10.EGL_NO_SURFACE) ctx else EGL10.EGL_NO_CONTEXT)
                egl.eglDestroySurface(display, win)
            }
            win = EGL10.EGL_NO_SURFACE; winOf = null; hasSurface = false
            releaseLater?.let { runCatching { it.release() } }; releaseLater = null
        }

        /** under [lock] */
        private fun dropContext() {
            if (ctx == EGL10.EGL_NO_CONTEXT) return
            egl.eglMakeCurrent(display, EGL10.EGL_NO_SURFACE, EGL10.EGL_NO_SURFACE, EGL10.EGL_NO_CONTEXT)
            if (pbuf != EGL10.EGL_NO_SURFACE) egl.eglDestroySurface(display, pbuf)
            egl.eglDestroyContext(display, ctx)
            ctx = EGL10.EGL_NO_CONTEXT; pbuf = EGL10.EGL_NO_SURFACE
        }
    }
}
