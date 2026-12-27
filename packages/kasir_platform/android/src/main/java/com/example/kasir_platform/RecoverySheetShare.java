package com.example.kasir_platform;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.ClipData;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.os.Handler;
import android.os.Looper;
import androidx.core.content.FileProvider;
import io.flutter.plugin.common.MethodChannel;
import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.util.Arrays;
import java.util.concurrent.Executor;

/** The chooser receives a read-only content URI with a bounded lifetime. */
final class RecoverySheetShare {
    private static final long LIFETIME_MS = 10 * 60 * 1000L;
    private static final int READ = Intent.FLAG_GRANT_READ_URI_PERMISSION;
    private final Handler main = new Handler(Looper.getMainLooper());
    private final Executor io;

    RecoverySheetShare(Executor io) {
        this.io = io;
    }

    private static File directory(Context context) {
        return new File(context.getCacheDir(), "skybee-recovery");
    }

    void prune(Context context) {
        io.execute(() -> {
            File[] files = directory(context).listFiles();
            if (files == null) return;
            long cutoff = System.currentTimeMillis() - LIFETIME_MS;
            for (File file : files) {
                if (file.getName().matches("recovery-[0-9]+\\.pdf") &&
                        file.isFile() && file.lastModified() <= cutoff) {
                    file.delete();
                }
            }
        });
    }

    void share(Activity owner, byte[] bytes, MethodChannel.Result result) {
        share(owner, bytes, result, "SkyBee-Recovery-Sheet.pdf");
    }

    void share(Activity owner, byte[] bytes, MethodChannel.Result result, String displayName) {
        stage(owner, bytes, result, displayName, false, false);
    }

    void shareReceipt(Activity owner, byte[] bytes, MethodChannel.Result result, String displayName) {
        if (displayName == null || !displayName.matches("struk-skybee-[A-Za-z0-9_-]{1,55}-[0-9]{8}-[0-9]{6}\\.pdf")) {
            if (bytes != null) Arrays.fill(bytes, (byte) 0);
            unavailable(result);
            return;
        }
        stage(owner, bytes, result, displayName, true, false);
    }

    void openModeComparison(Activity owner, byte[] bytes, MethodChannel.Result result, String name) {
        if (!"skybee-store-modes-id.pdf".equals(name) && !"skybee-store-modes-en.pdf".equals(name)) {
            unavailable(result);
            return;
        }
        stage(owner, bytes, result, name, false, true);
    }

    private void stage(Activity owner, byte[] bytes, MethodChannel.Result result,
                       String displayName, boolean receipt, boolean view) {
        boolean valid = receipt
                ? bytes != null && bytes.length > 5 && bytes.length <= 8 * 1024 * 1024
                    && bytes[0] == '%' && bytes[1] == 'P' && bytes[2] == 'D' && bytes[3] == 'F' && bytes[4] == '-'
                : RecoverySheetPdf.isPdf(bytes);
        if (owner == null || !owner.hasWindowFocus() || !valid) {
            if (bytes != null) Arrays.fill(bytes, (byte) 0);
            unavailable(result);
            return;
        }
        Context context = owner.getApplicationContext();
        io.execute(() -> {
            File file = null;
            try {
                File directory = directory(context);
                if (!directory.isDirectory() && !directory.mkdirs()) throw new IOException();
                file = File.createTempFile("recovery-", ".pdf", directory);
                try (FileOutputStream output = new FileOutputStream(file)) {
                    output.write(bytes);
                }
                File owned = file;
                main.post(() -> launch(owner, context, owned, result, displayName, view));
            } catch (Exception failure) {
                if (file != null) file.delete();
                main.post(() -> unavailable(result));
            } finally {
                Arrays.fill(bytes, (byte) 0);
            }
        });
    }

    private void launch(Activity owner, Context context, File file, MethodChannel.Result result,
                        String displayName, boolean view) {
        Uri uri = null;
        try {
            if (!owner.hasWindowFocus() || owner.isFinishing() || owner.isDestroyed()) {
                throw new IllegalStateException();
            }
            uri = FileProvider.getUriForFile(context, context.getPackageName() + ".recovery",
                    file, displayName);
            Intent intent = view
                    ? new Intent(Intent.ACTION_VIEW).setDataAndType(uri, "application/pdf")
                    : new Intent(Intent.ACTION_SEND).setType("application/pdf")
                        .putExtra(Intent.EXTRA_STREAM, uri);
            intent.addFlags(READ);
            intent.setClipData(ClipData.newRawUri(displayName, uri));
            owner.startActivity(view ? intent : Intent.createChooser(intent, null));
            Uri granted = uri;
            main.postDelayed(() -> remove(context, file, granted), LIFETIME_MS);
            result.success(true);
        } catch (ActivityNotFoundException noViewer) {
            remove(context, file, uri);
            if (view) result.success(false);
            else unavailable(result);
        } catch (Exception failure) {
            remove(context, file, uri);
            unavailable(result);
        }
    }

    void shareText(Activity owner, String text, MethodChannel.Result result) {
        try {
            if (owner == null || !owner.hasWindowFocus() || text == null ||
                    text.isEmpty() || text.length() > 55000) throw new IllegalArgumentException();
            Intent send = new Intent(Intent.ACTION_SEND).setType("text/plain")
                    .putExtra(Intent.EXTRA_TEXT, text);
            owner.startActivity(Intent.createChooser(send, null));
            result.success(true);
        } catch (Exception error) {
            unavailable(result);
        }
    }

    private void remove(Context context, File file, Uri uri) {
        if (uri != null) context.revokeUriPermission(uri, READ);
        io.execute(file::delete);
    }

    private static void unavailable(MethodChannel.Result result) {
        result.error("recovery_share_unavailable", "Recovery sheet share unavailable.", null);
    }
}
