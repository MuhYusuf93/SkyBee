package com.example.kasir_platform;

import android.app.Activity;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.CancellationSignal;
import android.os.Handler;
import android.os.Looper;
import android.os.ParcelFileDescriptor;
import android.os.PersistableBundle;
import android.print.PageRange;
import android.print.PrintAttributes;
import android.print.PrintDocumentAdapter;
import android.print.PrintDocumentInfo;
import android.print.PrintManager;
import java.io.FileOutputStream;
import java.io.IOException;
import java.util.Arrays;
import java.util.UUID;
import java.util.concurrent.Executor;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/** Exports an already-authorized Owner PIN sheet. No credential store access. */
final class OwnerPinRecoveryOutput {
    private static final String CLIP_OWNER = "com.skybee.ownerRecoveryClip";
    private static final long CLIP_LIFETIME_MS = 60000;
    private static final String FILENAME = "SkyBee-PIN-Recovery.pdf";
    private final Handler main = new Handler(Looper.getMainLooper());
    private final Executor io;
    private String ownedClip;
    private boolean clipExpired;

    OwnerPinRecoveryOutput(Executor io) {
        this.io = io;
    }

    boolean handle(Context context, Activity owner, MethodCall call, MethodChannel.Result result) {
        byte[] pdf = null;
        try {
            switch (call.method) {
                case "copyOwnerPinRecovery" -> {
                    requireForeground(owner);
                    String code = call.argument("code");
                    if (code == null || !code.matches("[A-F0-9]{32}")) throw new IllegalArgumentException();
                    copy(context, code);
                }
                case "clearOwnerPinRecoveryClipboard" -> { expireClipboard(context); }
                case "printOwnerPinRecovery" -> {
                    pdf = call.argument("bytes");
                    requireForeground(owner);
                    if (!RecoverySheetPdf.isPdf(pdf)) throw new IllegalArgumentException();
                    print(owner, pdf);
                    pdf = null; // The adapter now owns these bytes until onFinish.
                }
                case "composeOwnerPinRecoveryEmail" -> {
                    requireForeground(owner);
                    String subject = call.argument("subject");
                    String body = call.argument("body");
                    if (subject == null || subject.length() > 500 || body == null || body.length() > 5000) {
                        throw new IllegalArgumentException();
                    }
                    Uri email = Uri.parse("mailto:?subject=" + Uri.encode(subject) + "&body=" + Uri.encode(body));
                    owner.startActivity(new Intent(Intent.ACTION_SENDTO, email));
                }
                case "openModeWebsite" -> {
                    requireForeground(owner);
                    String url = call.argument("url");
                    Uri page = Uri.parse(url == null ? "" : url);
                    if (!"https".equals(page.getScheme()) || page.getHost() == null
                            || page.getUserInfo() != null) throw new IllegalArgumentException();
                    owner.startActivity(new Intent(Intent.ACTION_VIEW, page));
                }
                default -> { return false; }
            }
            result.success(true);
        } catch (Exception failure) {
            result.error("owner_recovery_output_unavailable", null, null);
        } finally {
            if (pdf != null) Arrays.fill(pdf, (byte) 0);
        }
        return true;
    }

    private static void requireForeground(Activity owner) {
        if (owner == null || owner.isFinishing() || !owner.hasWindowFocus()) {
            throw new IllegalStateException();
        }
    }

    private void copy(Context context, String code) {
        ClipboardManager clipboard = context.getSystemService(ClipboardManager.class);
        String token = UUID.randomUUID().toString();
        ClipData clip = ClipData.newPlainText("PIN recovery code", code);
        PersistableBundle extras = new PersistableBundle();
        extras.putBoolean("android.content.extra.IS_SENSITIVE", true);
        extras.putString(CLIP_OWNER, token);
        clip.getDescription().setExtras(extras);
        clipboard.setPrimaryClip(clip);
        ownedClip = token;
        clipExpired = false;
        main.postDelayed(() -> {
            if (token.equals(ownedClip)) expireClipboard(context);
        }, CLIP_LIFETIME_MS);
    }

    /** Never read clip text or replace content from a different copy operation.
     * Android may deny clipboard access until we regain foreground focus. */
    void expireClipboard(Context context) {
        if (ownedClip == null) return;
        clipExpired = true;
        try {
            ClipboardManager clipboard = context.getSystemService(ClipboardManager.class);
            var description = clipboard.getPrimaryClipDescription();
            if (description == null) return;
            PersistableBundle extras = description.getExtras();
            if (extras != null && ownedClip.equals(extras.getString(CLIP_OWNER))) {
                if (Build.VERSION.SDK_INT >= 28) clipboard.clearPrimaryClip();
                else clipboard.setPrimaryClip(ClipData.newPlainText("", ""));
            }
            ownedClip = null;
        } catch (RuntimeException ignored) {
            // A vendor restriction or temporarily unavailable clipboard can
            // deny cleanup here. Retry the owned clip when the window returns.
        }
    }

    void windowFocused(Context context) {
        if (clipExpired) expireClipboard(context);
    }

    private void print(Activity owner, byte[] bytes) {
        PrintManager printer = owner.getSystemService(PrintManager.class);
        printer.print(FILENAME, new PrintDocumentAdapter() {
            @Override public void onLayout(PrintAttributes oldAttributes, PrintAttributes newAttributes,
                    CancellationSignal signal, LayoutResultCallback result, Bundle extras) {
                if (signal.isCanceled()) result.onLayoutCancelled();
                else result.onLayoutFinished(new PrintDocumentInfo.Builder(FILENAME)
                        .setContentType(PrintDocumentInfo.CONTENT_TYPE_DOCUMENT).setPageCount(1).build(),
                        !newAttributes.equals(oldAttributes));
            }

            @Override public void onWrite(PageRange[] pages, ParcelFileDescriptor target,
                    CancellationSignal signal, WriteResultCallback result) {
                byte[] snapshot = bytes.clone();
                io.execute(() -> {
                    try (var output = new ParcelFileDescriptor.AutoCloseOutputStream(target)) {
                        if (!signal.isCanceled()) output.write(snapshot);
                    } catch (IOException ignored) {
                        main.post(() -> result.onWriteFailed(null));
                        return;
                    } finally {
                        Arrays.fill(snapshot, (byte) 0);
                    }
                    main.post(() -> {
                        if (signal.isCanceled()) result.onWriteCancelled();
                        else result.onWriteFinished(new PageRange[]{new PageRange(0, 0)});
                    });
                });
            }

            @Override public void onFinish() {
                Arrays.fill(bytes, (byte) 0);
            }
        }, new PrintAttributes.Builder().setMediaSize(PrintAttributes.MediaSize.ISO_A4).build());
    }
}
