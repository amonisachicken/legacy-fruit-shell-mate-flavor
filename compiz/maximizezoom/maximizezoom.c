/*
 * maximizezoom - pure zoom animation for Compiz maximize/unmaximize
 *
 * A small standalone Compiz 0.8 plugin.  When a window's full-maximize
 * state changes, it stores the old decorated rectangle and animates the
 * window's painting transform from the old rectangle to the new one.
 * It does not alter window geometry, focus, grid placement or client state.
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#define _GNU_SOURCE

#include <compiz-core.h>
#include <math.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MZ_PLUGIN_NAME "maximizezoom"
#define MZ_DEFAULT_DURATION 280.0f
#define MZ_OPTION_DURATION 0
#define MZ_OPTION_NUM 1

#define MZ_WIN_X(w) ((w)->attrib.x - (w)->output.left)
#define MZ_WIN_Y(w) ((w)->attrib.y - (w)->output.top)
#define MZ_WIN_W(w) ((w)->width + (w)->output.left + (w)->output.right)
#define MZ_WIN_H(w) ((w)->height + (w)->output.top + (w)->output.bottom)

static int mzDisplayPrivateIndex = -1;
static CompMetadata mzMetadata;

static const CompMetadataOptionInfo mzScreenOptionInfo[] = {
    { "duration", "int", "<min>50</min><max>2000</max>", 0, 0 }
};

static void
mzDebug (const char *fmt, ...)
{
    va_list ap;
    FILE *fp;

    if (!getenv ("MAXIMIZEZOOM_DEBUG"))
	return;

    fp = fopen ("/tmp/maximizezoom.log", "a");
    if (!fp)
	return;

    va_start (ap, fmt);
    vfprintf (fp, fmt, ap);
    va_end (ap);
    fputc ('\n', fp);
    fclose (fp);
}

typedef struct _MzWindow
{
    Bool     pending;
    Bool     animating;
    int      pendingFrames;
    float    elapsed;
    float    duration;

    int      oldX, oldY, oldW, oldH;
    int      newX, newY, newW, newH;
    float    progress;

    Bool     lastValid;
    float    lastLeft, lastTop, lastRight, lastBottom;
} MzWindow;

typedef struct _MzScreen
{
    int windowPrivateIndex;
    CompOption opt[MZ_OPTION_NUM];

    Bool                        active;

    WindowStateChangeNotifyProc windowStateChangeNotify;
    PreparePaintScreenProc      preparePaintScreen;
    DonePaintScreenProc         donePaintScreen;
    PaintOutputProc             paintOutput;
    PaintWindowProc             paintWindow;
} MzScreen;

typedef struct _MzDisplay
{
    int screenPrivateIndex;
} MzDisplay;

#define MZ_GET_DISPLAY(d) \
    ((MzDisplay *) (d)->base.privates[mzDisplayPrivateIndex].ptr)
#define MZ_DISPLAY(d) \
    MzDisplay *mzd = MZ_GET_DISPLAY (d)

#define MZ_GET_SCREEN(s, d) \
    ((MzScreen *) (s)->base.privates[(d)->screenPrivateIndex].ptr)
#define MZ_SCREEN(s) \
    MzScreen *mzs = MZ_GET_SCREEN (s, MZ_GET_DISPLAY (s->display))

#define MZ_GET_WINDOW(w, ms) \
    ((MzWindow *) (w)->base.privates[(ms)->windowPrivateIndex].ptr)
#define MZ_WINDOW(w) \
    MzWindow *mzw = MZ_GET_WINDOW (w, MZ_GET_SCREEN ((w)->screen, \
                          MZ_GET_DISPLAY ((w)->screen->display)))

static void
mzGetWindowRect (CompWindow *w,
                 int        *x,
                 int        *y,
                 int        *width,
                 int        *height)
{
    *x = MZ_WIN_X (w);
    *y = MZ_WIN_Y (w);
    *width = MZ_WIN_W (w);
    *height = MZ_WIN_H (w);
}

static Bool
mzIsFullMaximized (unsigned int state)
{
    return ((state & MAXIMIZE_STATE) == MAXIMIZE_STATE);
}

static float
mzEase (float p)
{
    if (p < 0.0f)
        p = 0.0f;
    if (p > 1.0f)
        p = 1.0f;

    /* ease-out cubic */
    return 1.0f - powf (1.0f - p, 3.0f);
}

static void
mzVisualBounds (MzWindow *z,
                float     e,
                float    *left,
                float    *top,
                float    *right,
                float    *bottom)
{
    float oldCx = z->oldX + z->oldW / 2.0f;
    float oldCy = z->oldY + z->oldH / 2.0f;
    float newCx = z->newX + z->newW / 2.0f;
    float newCy = z->newY + z->newH / 2.0f;
    float cx = oldCx + (newCx - oldCx) * e;
    float cy = oldCy + (newCy - oldCy) * e;
    float width = z->oldW + (z->newW - z->oldW) * e;
    float height = z->oldH + (z->newH - z->oldH) * e;

    *left = cx - width / 2.0f;
    *top = cy - height / 2.0f;
    *right = *left + width;
    *bottom = *top + height;
}

static void
mzDamageBounds (CompWindow *w,
                float      left,
                float      top,
                float      right,
                float      bottom)
{
    REGION   region;
    int      x1, y1, x2, y2;

    x1 = (int) floorf (left) - 2;
    y1 = (int) floorf (top) - 2;
    x2 = (int) ceilf (right) + 2;
    y2 = (int) ceilf (bottom) + 2;

    if (x1 < 0)
        x1 = 0;
    if (y1 < 0)
        y1 = 0;
    if (x2 > w->screen->width)
        x2 = w->screen->width;
    if (y2 > w->screen->height)
        y2 = w->screen->height;

    if (x1 >= x2 || y1 >= y2)
        return;

    region.rects = &region.extents;
    region.numRects = region.size = 1;
    region.extents.x1 = x1;
    region.extents.y1 = y1;
    region.extents.x2 = x2;
    region.extents.y2 = y2;

    damageScreenRegion (w->screen, &region);
}

static void
mzDamageVisualPair (CompWindow *w,
                    float      l1, float t1, float r1, float b1,
                    float      l2, float t2, float r2, float b2)
{
    mzDamageBounds (w,
                    MIN (l1, l2), MIN (t1, t2),
                    MAX (r1, r2), MAX (b1, b2));
}

static void
mzWindowStateChangeNotify (CompWindow   *w,
                           unsigned int lastState)
{
    MZ_SCREEN (w->screen);
    MZ_WINDOW (w);

    if (mzw && w->mapNum)
    {
        Bool wasFull = mzIsFullMaximized (lastState);
        Bool nowFull = mzIsFullMaximized (w->state);

        if (wasFull != nowFull)
        {
            mzGetWindowRect (w, &mzw->oldX, &mzw->oldY,
                             &mzw->oldW, &mzw->oldH);

            mzw->newX = mzw->oldX;
            mzw->newY = mzw->oldY;
            mzw->newW = mzw->oldW;
            mzw->newH = mzw->oldH;
            mzw->pending = TRUE;
            mzw->pendingFrames = 0;
            mzw->animating = FALSE;
            mzw->elapsed = 0.0f;
            mzw->progress = 0.0f;
            mzw->lastValid = FALSE;

            mzDebug ("state change win=%lx old=%d,%d,%d,%d full=%d->%d",
                     (unsigned long) w->id,
                     mzw->oldX, mzw->oldY, mzw->oldW, mzw->oldH,
                     wasFull, nowFull);
        }
    }

    UNWRAP (mzs, w->screen, windowStateChangeNotify);
    (*w->screen->windowStateChangeNotify) (w, lastState);
    WRAP (mzs, w->screen, windowStateChangeNotify, mzWindowStateChangeNotify);
}

static void
mzPreparePaintScreen (CompScreen *s,
                      int        msSinceLastPaint)
{
    CompWindow *w;
    Bool       active = FALSE;

    MZ_SCREEN (s);

    for (w = s->windows; w; w = w->next)
    {
        MzWindow *mzw;
        int      x, y, width, height;

        if (!w->mapNum)
            continue;

        mzw = MZ_GET_WINDOW (w, mzs);
        if (!mzw)
            continue;

        mzGetWindowRect (w, &x, &y, &width, &height);

        if (mzw->pending)
        {
            mzw->pendingFrames++;

            if (width > 0 && height > 0 &&
                (x != mzw->oldX || y != mzw->oldY ||
                 width != mzw->oldW || height != mzw->oldH))
            {
                mzw->newX = x;
                mzw->newY = y;
                mzw->newW = width;
                mzw->newH = height;
                mzw->pending = FALSE;
                mzw->animating = TRUE;
                mzw->elapsed = 0.0f;
                mzw->progress = 0.0f;
                mzw->duration = mzs->opt[MZ_OPTION_DURATION].value.i;
                if (mzw->duration < 50.0f)
                    mzw->duration = MZ_DEFAULT_DURATION;

                /* The maximize/unmaximize configure itself has damaged the
                 * new geometry.  Also cover the old rectangle once so the
                 * first scaled frame has no stale pixels behind it. */
                mzDamageVisualPair (w,
                                    mzw->oldX, mzw->oldY,
                                    mzw->oldX + mzw->oldW,
                                    mzw->oldY + mzw->oldH,
                                    mzw->newX, mzw->newY,
                                    mzw->newX + mzw->newW,
                                    mzw->newY + mzw->newH);

                mzw->lastValid = TRUE;
                mzw->lastLeft = mzw->oldX;
                mzw->lastTop = mzw->oldY;
                mzw->lastRight = mzw->oldX + mzw->oldW;
                mzw->lastBottom = mzw->oldY + mzw->oldH;

                mzDebug ("start win=%lx %d,%d,%d,%d -> %d,%d,%d,%d dur=%.0f",
                         (unsigned long) w->id,
                         mzw->oldX, mzw->oldY, mzw->oldW, mzw->oldH,
                         mzw->newX, mzw->newY, mzw->newW, mzw->newH,
                         mzw->duration);
            }
            else if (mzw->pendingFrames > 8)
            {
                /* Geometry did not change (or never arrived); don't get stuck. */
                mzw->pending = FALSE;
                mzDebug ("pending cleared without change win=%lx",
                         (unsigned long) w->id);
            }
        }

        if (mzw->animating)
        {
            float  e, left, top, right, bottom;

            if (x != mzw->newX || y != mzw->newY ||
                width != mzw->newW || height != mzw->newH)
            {
                mzw->newX = x;
                mzw->newY = y;
                mzw->newW = width;
                mzw->newH = height;
            }

            mzw->elapsed += msSinceLastPaint;
            mzw->progress = mzw->elapsed / mzw->duration;
            if (mzw->progress > 1.0f)
                mzw->progress = 1.0f;

            e = mzEase (mzw->progress);
            mzVisualBounds (mzw, e, &left, &top, &right, &bottom);

            if (mzw->lastValid)
                mzDamageVisualPair (w,
                                    mzw->lastLeft, mzw->lastTop,
                                    mzw->lastRight, mzw->lastBottom,
                                    left, top, right, bottom);

            mzw->lastValid = TRUE;
            mzw->lastLeft = left;
            mzw->lastTop = top;
            mzw->lastRight = right;
            mzw->lastBottom = bottom;

            if (mzw->progress >= 1.0f)
            {
                mzw->animating = FALSE;
                mzw->lastValid = FALSE;
                mzDebug ("done win=%lx", (unsigned long) w->id);
            }
            else
            {
                active = TRUE;
            }
        }
    }

    mzs->active = active;

    UNWRAP (mzs, s, preparePaintScreen);
    (*s->preparePaintScreen) (s, msSinceLastPaint);
    WRAP (mzs, s, preparePaintScreen, mzPreparePaintScreen);
}

static Bool
mzPaintOutput (CompScreen              *s,
               const ScreenPaintAttrib *sAttrib,
               const CompTransform     *transform,
               Region                   region,
               CompOutput              *output,
               unsigned int             mask)
{
    Bool status;

    MZ_SCREEN (s);

    if (mzs->active)
        mask |= PAINT_SCREEN_WITH_TRANSFORMED_WINDOWS_MASK;

    UNWRAP (mzs, s, paintOutput);
    status = (*s->paintOutput) (s, sAttrib, transform, region, output, mask);
    WRAP (mzs, s, paintOutput, mzPaintOutput);

    return status;
}

static void
mzDonePaintScreen (CompScreen *s)
{
    CompWindow *w;
    Bool       needMore = FALSE;

    MZ_SCREEN (s);

    for (w = s->windows; w; w = w->next)
    {
        MzWindow *mzw = MZ_GET_WINDOW (w, mzs);
        if (mzw && (mzw->animating || mzw->pending))
        {
            needMore = TRUE;
            break;
        }
    }

    if (needMore)
        damagePendingOnScreen (s);

    UNWRAP (mzs, s, donePaintScreen);
    (*s->donePaintScreen) (s);
    WRAP (mzs, s, donePaintScreen, mzDonePaintScreen);
}

static Bool
mzPaintWindow (CompWindow         *w,
               const WindowPaintAttrib *attrib,
               const CompTransform    *transform,
               Region             region,
               unsigned int       mask)
{
    Bool       status;
    MzWindow   *mzw;

    MZ_SCREEN (w->screen);
    mzw = MZ_GET_WINDOW (w, mzs);

    if (mzw && mzw->animating)
    {
        WindowPaintAttrib wAttrib = *attrib;
        CompTransform     wTransform = *transform;
        float             p, e, sx, sy;
        float             oldCx, oldCy, newCx, newCy, curCx, curCy;
        float             curW, curH;

        if (mzw->newW <= 0 || mzw->newH <= 0)
            goto out;

        p = mzw->progress;
        if (p < 0.0f) p = 0.0f;

        mzDebug ("paint win=%lx p=%.3f", (unsigned long) w->id, p);
        if (p > 1.0f) p = 1.0f;

        e = mzEase (p);

        oldCx = mzw->oldX + mzw->oldW / 2.0f;
        oldCy = mzw->oldY + mzw->oldH / 2.0f;
        newCx = mzw->newX + mzw->newW / 2.0f;
        newCy = mzw->newY + mzw->newH / 2.0f;

        curCx = oldCx + (newCx - oldCx) * e;
        curCy = oldCy + (newCy - oldCy) * e;
        curW  = mzw->oldW + (mzw->newW - mzw->oldW) * e;
        curH  = mzw->oldH + (mzw->newH - mzw->oldH) * e;

        if (curW <= 0.0f || curH <= 0.0f)
            goto out;

        sx = curW / mzw->newW;
        sy = curH / mzw->newH;

        matrixTranslate (&wTransform, newCx, newCy, 0.0f);
        matrixScale (&wTransform, sx, sy, 1.0f);
        matrixTranslate (&wTransform,
                         (curCx - newCx) / sx,
                         (curCy - newCy) / sy, 0.0f);
        matrixTranslate (&wTransform, -newCx, -newCy, 0.0f);

        wAttrib.xScale = 1.0f;
        wAttrib.yScale = 1.0f;
        mask |= PAINT_WINDOW_TRANSFORMED_MASK;

        UNWRAP (mzs, w->screen, paintWindow);
        status = (*w->screen->paintWindow) (w, &wAttrib, &wTransform,
                                             region, mask);
        WRAP (mzs, w->screen, paintWindow, mzPaintWindow);

        return status;
    }

out:
    UNWRAP (mzs, w->screen, paintWindow);
    status = (*w->screen->paintWindow) (w, attrib, transform, region, mask);
    WRAP (mzs, w->screen, paintWindow, mzPaintWindow);
    return status;
}

static Bool
mzInitDisplay (CompPlugin  *p,
               CompDisplay *d)
{
    MzDisplay *mzd;

    if (!checkPluginABI ("core", CORE_ABIVERSION))
        return FALSE;

    mzd = calloc (1, sizeof (MzDisplay));
    if (!mzd)
        return FALSE;

    mzd->screenPrivateIndex = allocateScreenPrivateIndex (d);
    if (mzd->screenPrivateIndex < 0)
    {
        free (mzd);
        return FALSE;
    }

    d->base.privates[mzDisplayPrivateIndex].ptr = mzd;

    return TRUE;
}

static void
mzFiniDisplay (CompPlugin  *p,
               CompDisplay *d)
{
    MZ_DISPLAY (d);

    freeScreenPrivateIndex (d, mzd->screenPrivateIndex);
    free (mzd);
}

static Bool
mzInitScreen (CompPlugin *p,
              CompScreen *s)
{
    MzScreen *mzs;

    mzs = calloc (1, sizeof (MzScreen));
    if (!mzs)
        return FALSE;

    if (!compInitScreenOptionsFromMetadata (s,
                                            &mzMetadata,
                                            mzScreenOptionInfo,
                                            mzs->opt,
                                            MZ_OPTION_NUM))
    {
        free (mzs);
        return FALSE;
    }

    mzs->windowPrivateIndex = allocateWindowPrivateIndex (s);
    if (mzs->windowPrivateIndex < 0)
    {
        compFiniScreenOptions (s, mzs->opt, MZ_OPTION_NUM);
        free (mzs);
        return FALSE;
    }

    s->base.privates[MZ_GET_DISPLAY (s->display)->screenPrivateIndex].ptr = mzs;

    WRAP (mzs, s, windowStateChangeNotify, mzWindowStateChangeNotify);
    WRAP (mzs, s, preparePaintScreen, mzPreparePaintScreen);
    WRAP (mzs, s, donePaintScreen, mzDonePaintScreen);
    WRAP (mzs, s, paintOutput, mzPaintOutput);
    WRAP (mzs, s, paintWindow, mzPaintWindow);

    return TRUE;
}

static void
mzFiniScreen (CompPlugin *p,
              CompScreen *s)
{
    MZ_SCREEN (s);

    UNWRAP (mzs, s, windowStateChangeNotify);
    UNWRAP (mzs, s, preparePaintScreen);
    UNWRAP (mzs, s, donePaintScreen);
    UNWRAP (mzs, s, paintOutput);
    UNWRAP (mzs, s, paintWindow);

    freeWindowPrivateIndex (s, mzs->windowPrivateIndex);
    compFiniScreenOptions (s, mzs->opt, MZ_OPTION_NUM);
    free (mzs);
}

static Bool
mzInitWindow (CompPlugin *p,
              CompWindow *w)
{
    MzWindow *mzw;

    MZ_SCREEN (w->screen);
    mzw = calloc (1, sizeof (MzWindow));
    if (!mzw)
        return FALSE;

    mzw->duration = mzs->opt[MZ_OPTION_DURATION].value.i;
    if (mzw->duration < 50.0f)
        mzw->duration = MZ_DEFAULT_DURATION;

    w->base.privates[mzs->windowPrivateIndex].ptr = mzw;

    return TRUE;
}

static void
mzFiniWindow (CompPlugin *p,
              CompWindow *w)
{
    MZ_WINDOW (w);
    free (mzw);
}

static CompOption *
mzGetScreenOptions (CompPlugin *plugin,
                    CompScreen *screen,
                    int        *count)
{
    MZ_SCREEN (screen);

    *count = MZ_OPTION_NUM;
    return mzs->opt;
}

static Bool
mzSetScreenOption (CompPlugin      *plugin,
                   CompScreen      *screen,
                   const char      *name,
                   CompOptionValue *value)
{
    CompOption *o;

    MZ_SCREEN (screen);

    o = compFindOption (mzs->opt, MZ_OPTION_NUM, name, NULL);
    if (!o)
        return FALSE;

    return compSetScreenOption (screen, o, value);
}

static CompOption *
mzGetObjectOptions (CompPlugin *plugin,
                    CompObject *object,
                    int        *count)
{
    static GetPluginObjectOptionsProc dispTab[] = {
        (GetPluginObjectOptionsProc) 0,
        (GetPluginObjectOptionsProc) 0,
        (GetPluginObjectOptionsProc) mzGetScreenOptions
    };

    *count = 0;
    RETURN_DISPATCH (object, dispTab, ARRAY_SIZE (dispTab), NULL,
                     (plugin, object, count));
}

static CompBool
mzSetObjectOption (CompPlugin      *plugin,
                   CompObject      *object,
                   const char      *name,
                   CompOptionValue *value)
{
    static SetPluginObjectOptionProc dispTab[] = {
        (SetPluginObjectOptionProc) 0,
        (SetPluginObjectOptionProc) 0,
        (SetPluginObjectOptionProc) mzSetScreenOption
    };

    RETURN_DISPATCH (object, dispTab, ARRAY_SIZE (dispTab), FALSE,
                     (plugin, object, name, value));
}

static CompBool
mzInitObject (CompPlugin *p,
              CompObject *o)
{
    static InitPluginObjectProc dispTab[] = {
        (InitPluginObjectProc) 0,
        (InitPluginObjectProc) mzInitDisplay,
        (InitPluginObjectProc) mzInitScreen,
        (InitPluginObjectProc) mzInitWindow
    };

    RETURN_DISPATCH (o, dispTab, ARRAY_SIZE (dispTab), TRUE, (p, o));
}

static void
mzFiniObject (CompPlugin *p,
              CompObject *o)
{
    static FiniPluginObjectProc dispTab[] = {
        (FiniPluginObjectProc) 0,
        (FiniPluginObjectProc) mzFiniDisplay,
        (FiniPluginObjectProc) mzFiniScreen,
        (FiniPluginObjectProc) mzFiniWindow
    };

    DISPATCH (o, dispTab, ARRAY_SIZE (dispTab), (p, o));
}

static Bool
mzInit (CompPlugin *p)
{
    if (!compInitPluginMetadataFromInfo (&mzMetadata,
                                         p->vTable->name,
                                         0, 0,
                                         mzScreenOptionInfo,
                                         MZ_OPTION_NUM))
        return FALSE;

    mzDisplayPrivateIndex = allocateDisplayPrivateIndex ();
    if (mzDisplayPrivateIndex < 0)
    {
        compFiniMetadata (&mzMetadata);
        return FALSE;
    }

    compAddMetadataFromFile (&mzMetadata, p->vTable->name);

    return TRUE;
}

static void
mzFini (CompPlugin *p)
{
    if (mzDisplayPrivateIndex >= 0)
        freeDisplayPrivateIndex (mzDisplayPrivateIndex);
    compFiniMetadata (&mzMetadata);
}

static CompMetadata *
mzGetMetadata (CompPlugin *plugin)
{
    return &mzMetadata;
}

static CompPluginVTable mzVTable = {
    MZ_PLUGIN_NAME,
    mzGetMetadata,
    mzInit,
    mzFini,
    mzInitObject,
    mzFiniObject,
    mzGetObjectOptions,
    mzSetObjectOption
};

CompPluginVTable *
getCompPluginInfo20070830 (void)
{
    return &mzVTable;
}
