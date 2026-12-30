package com.example.kasir_platform;

import android.content.Context;
import android.content.Intent;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.Manifest;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.os.PersistableBundle;
import android.os.ResultReceiver;
import android.os.Bundle;
import android.os.VibrationAttributes;
import android.os.VibrationEffect;
import android.os.VibratorManager;
import android.provider.Settings;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyInfo;
import android.security.keystore.KeyProperties;
import android.util.AtomicFile;
import android.util.Base64;
import androidx.annotation.NonNull;
import com.google.crypto.tink.subtle.AesGcmHkdfStreaming;
import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.embedding.engine.plugins.activity.ActivityAware;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;
import io.flutter.plugin.common.PluginRegistry;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.EventChannel;
import java.io.*;
import java.nio.channels.FileLock;
import java.nio.charset.StandardCharsets;
import java.security.*;
import java.util.*;
import java.util.concurrent.*;
import javax.crypto.*;
import javax.crypto.spec.GCMParameterSpec;

/** Android Keystore wrapping, process/file exclusion and bounded streaming I/O.
 * The OS releases the file lock on process death; no worker keeps a DB connection
 * beyond its lease. Errors deliberately omit key material and exception details.
 */
public final class KasirPlatformPlugin implements FlutterPlugin, MethodChannel.MethodCallHandler, ActivityAware,
    PluginRegistry.ActivityResultListener, PluginRegistry.RequestPermissionsResultListener {
    private Context context;
    private MethodChannel channel;
    private EventChannel printerEvents;
    private EventChannel.EventSink printerEventSink;
    private ActivityPluginBinding activity;
    private PrinterBluetooth bluetooth;
    private PrinterUsb usb;
    private volatile String activePrinter;
    private volatile String connectingPrinter;
    private StrongBiometricsBridge biometrics;
    private WifiDirectBridge wifiDirect;
    private final ScreenPrivacyWindow screenPrivacy = new ScreenPrivacyWindow();
    private final DocumentPicker picker=new DocumentPicker(IO);
    private final ReportDocumentExport reportPicker=new ReportDocumentExport(IO);
    private final RecoverySheetShare recoveryShare=new RecoverySheetShare(IO);
    private final OwnerPinRecoveryOutput ownerPinOutput=new OwnerPinRecoveryOutput(IO);
    private final android.view.ViewTreeObserver.OnWindowFocusChangeListener recoveryClipboardFocus =
            focused -> { if (focused) ownerPinOutput.windowFocused(context); };
    private MethodChannel.Result permissionResult;
    private static final ExecutorService IO = Executors.newCachedThreadPool();
    private static final Map<String,Semaphore> GATES = new ConcurrentHashMap<>();
    private static final Map<String, Lease> LEASES = new ConcurrentHashMap<>();
    private static final String ALIAS = "kasir.m5.wrap.v1";
    private static final Object SECRETS = new Object();
    private final Handler main = new Handler(Looper.getMainLooper());
    private final Set<String> owned = ConcurrentHashMap.newKeySet();
    private final Set<String> lanOwners = new HashSet<>();
    private boolean detached;
    private record Lease(RandomAccessFile file, FileLock lock, Semaphore gate) {}

    @Override public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        detached = false;
        context = binding.getApplicationContext();
        recoveryShare.prune(context);
        bluetooth=new PrinterBluetooth(context,this::printerChanged);
        usb=new PrinterUsb(context,IO,this::printerChanged);
        biometrics=new StrongBiometricsBridge(context);
        wifiDirect = new WifiDirectBridge(context);
        channel = new MethodChannel(binding.getBinaryMessenger(), "kasir_app/platform");
        channel.setMethodCallHandler(this);
        printerEvents=new EventChannel(binding.getBinaryMessenger(),"kasir_app/printer_status");
        printerEvents.setStreamHandler(new EventChannel.StreamHandler() {
            @Override public void onListen(Object arguments, EventChannel.EventSink events) {
                printerEventSink=events;
            }
            @Override public void onCancel(Object arguments) { printerEventSink=null; }
        });
    }
    @Override public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        detached = true;
        wifiDirect.close();
        for (String owner : lanOwners) LanHostService.stop(owner);
        lanOwners.clear();
        channel.setMethodCallHandler(null);
        printerEvents.setStreamHandler(null);
        printerEventSink=null;
        bluetooth.dispose();picker.detach();reportPicker.dispose();
        usb.dispose();
        biometrics.dispose();
        // The engine owner drains DB work before detaching. Process death is
        // handled by the kernel, not by deleting a lock file or a database.
        for (String token : owned) { try { release(token); } catch (Exception ignored) {} }
    }
    @Override public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        if (call.method.equals("operationFeedbackRead") || call.method.equals("operationFeedbackWrite")) {
            final boolean read = call.method.equals("operationFeedbackRead");
            final Integer flags = call.argument("flags");
            IO.execute(() -> {
                try {
                    var prefs = context.getSharedPreferences("kasir-operational-feedback", Context.MODE_PRIVATE);
                    Object value = read ? prefs.getInt("flags", 3)
                        : flags != null && flags >= 0 && flags <= 3 && prefs.edit().putInt("flags", flags).commit();
                    main.post(() -> result.success(value));
                } catch (Exception ignored) {
                    main.post(() -> result.error("feedback_settings_unavailable", null, null));
                }
            });
            return;
        }
        if (call.method.equals("operationFeedbackTone")) {
            final boolean success = Boolean.TRUE.equals(call.argument("success"));
            IO.execute(() -> {
                android.media.ToneGenerator tone = null;
                try {
                    int duration = success ? 110 : 155;
                    tone = new android.media.ToneGenerator(android.media.AudioManager.STREAM_NOTIFICATION, 65);
                    tone.startTone(success ? android.media.ToneGenerator.TONE_PROP_ACK
                        : android.media.ToneGenerator.TONE_PROP_NACK, duration);
                    final android.media.ToneGenerator playing = tone;
                    main.postDelayed(playing::release, duration + 50);
                    main.post(() -> result.success(true));
                } catch (RuntimeException ignored) {
                    if (tone != null) tone.release();
                    main.post(() -> result.success(false));
                }
            });
            return;
        }
        if (call.method.equals("operationFeedbackBackupPulse")) {
            result.success(playBackupPulse());
            return;
        }
        if (call.method.startsWith("wifiDirect")) {
            wifiDirect.call(call, activity == null ? null : activity.getActivity(), result);
            return;
        }
        if (call.method.equals("lanHostStart")) {
            String owner = call.argument("owner");
            if (activity == null || !activity.getActivity().hasWindowFocus()) {
                result.error("lan_host_foreground_required", "Open the host app before activation.", null);
                return;
            }
            try {
                lanOwners.add(owner);
                LanHostService.start(context, owner, call.argument("title"), call.argument("text"),
                        new ResultReceiver(main) {
                            @Override protected void onReceiveResult(int code, Bundle data) {
                                if (detached) {
                                    LanHostService.stop(owner);
                                    return;
                                }
                                if (code != 1) lanOwners.remove(owner);
                                result.success(code == 1);
                            }
                        });
            } catch (RuntimeException error) {
                lanOwners.remove(owner);
                result.error("lan_host_unavailable", "LAN host service unavailable.", null);
            }
            return;
        }
        if (call.method.equals("lanHostStop")) {
            String owner = call.argument("owner");
            if (lanOwners.remove(owner)) LanHostService.stop(owner);
            result.success(true);
            return;
        }
        if (call.method.equals("lanHostStatus")) {
            result.success(LanHostService.status());
            return;
        }
        if(call.method.equals("openContactUrl")) {
            try {
                String url=call.argument("url");
                boolean phone=Boolean.TRUE.equals(call.argument("phone"));
                if(activity==null||!activity.getActivity().hasWindowFocus()||url==null||url.length()>2048)throw new IllegalStateException();
                java.net.URI parsed=new java.net.URI(url);
                if(!Set.of("http","https").contains(parsed.getScheme())||parsed.getHost()==null||parsed.getRawUserInfo()!=null)throw new IllegalArgumentException();
                if(phone&&!url.matches("https://wa[.]me/[1-9][0-9]{6,14}"))throw new IllegalArgumentException();
                Intent intent=new Intent(Intent.ACTION_VIEW,android.net.Uri.parse(url));
                intent.addCategory(Intent.CATEGORY_BROWSABLE);
                boolean opened=false;
                if(phone) {
                    for(String target:List.of("com.whatsapp","com.whatsapp.w4b")) {
                        try {activity.getActivity().startActivity(new Intent(intent).setPackage(target));opened=true;break;}
                        catch(android.content.ActivityNotFoundException unavailable) { /* Try the other installed WhatsApp variant. */ }
                    }
                }
                if(!opened)activity.getActivity().startActivity(intent);
                // Opens a destination only: no message text or automatic send.
                result.success(true);
            } catch(Exception error) {result.error("contact_url_unavailable","Contact destination unavailable.",null);}
            return;
        }
        if(call.method.equals("openAppSettings")) {
            try {
                // Explicit foreground help only. The user owns any OS change;
                // no optimization whitelist, exact alarm or OEM private intent.
                if(activity==null||!activity.getActivity().hasWindowFocus())throw new IllegalStateException();
                Intent intent=new Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                    android.net.Uri.fromParts("package",context.getPackageName(),null));
                activity.getActivity().startActivity(intent);
                result.success(true);
            } catch(Exception error) { result.error("app_settings_unavailable","App settings unavailable.",null); }
            return;
        }
        if (call.method.equals("storeUiRead") || call.method.equals("storeUiWrite")) {
            final String scope = call.argument("scope");
            final Integer flags = call.argument("flags");
            final boolean read = call.method.equals("storeUiRead");
            if (scope == null || !scope.matches("[a-f0-9]{64}") ||
                (!read && (flags == null || flags < 0 || flags > 63))) {
                result.error("invalid_scope", "Invalid store display preference.", null);
                return;
            }
            IO.execute(() -> {
                try {
                    android.content.SharedPreferences preferences = context.getSharedPreferences(
                        "kasir-store-ui", Context.MODE_PRIVATE);
                    Object value = read
                        ? preferences.contains(scope) ? preferences.getInt(scope, 7) : null
                        : preferences.edit().putInt(scope, flags).commit();
                    main.post(() -> result.success(value));
                } catch (Exception error) {
                    main.post(() -> result.error("store_ui_unavailable", "Store preferences unavailable.", null));
                }
            });
            return;
        }
        if (call.method.equals("settingsHistoryRead") || call.method.equals("settingsHistoryWrite")) {
            final String scope = call.argument("scope");
            final String value = call.argument("value");
            final boolean read = call.method.equals("settingsHistoryRead");
            if (scope == null || !scope.matches("[a-f0-9]{64}") ||
                    (!read && (value == null || value.length() > 512))) {
                result.error("invalid_scope", "Invalid settings history preference.", null);
                return;
            }
            IO.execute(() -> {
                try {
                    android.content.SharedPreferences preferences = context.getSharedPreferences(
                        "kasir-settings-history-" + scope, Context.MODE_PRIVATE);
                    Object response = read
                        ? preferences.getString("v1", null)
                        : "[]".equals(value)
                            ? preferences.edit().remove("v1").commit()
                            : preferences.edit().putString("v1", value).commit();
                    main.post(() -> result.success(response));
                } catch (Exception error) {
                    main.post(() -> result.error("settings_history_unavailable", "Settings history unavailable.", null));
                }
            });
            return;
        }
        if(call.method.equals("appearanceRead") || call.method.equals("appearanceWrite") || call.method.equals("appearanceClearFixture")) {
            final String namespace=call.argument("namespace");
            if(namespace!=null && !namespace.isEmpty() &&
                (!context.getPackageName().equals("com.example.kasir_app.integration") || !namespace.matches("test-m51-[0-9]{10,20}"))) {
                result.error("invalid_scope","Isolated appearance namespace required.",null);return;
            }
            if(call.method.equals("appearanceClearFixture") && (namespace==null || namespace.isEmpty())) {
                result.error("invalid_scope","Only a named fixture can be cleared.",null);return;
            }
            IO.execute(() -> {
                try {
                    android.content.SharedPreferences preferences=context.getSharedPreferences("kasir-local-appearance"+
                        (namespace==null || namespace.isEmpty()?"":"-"+namespace),Context.MODE_PRIVATE);
                    if(call.method.equals("appearanceClearFixture")) {
                        boolean cleared=preferences.edit().clear().commit();main.post(() -> result.success(cleared));return;
                    }
                    if(call.method.equals("appearanceRead")) {
                        String value=preferences.getString("v1",null);
                        main.post(() -> result.success(value));
                    } else {
                        String value=call.argument("value");
                        if(value==null || value.length()>2048)throw new IllegalArgumentException();
                        org.json.JSONObject parsed=new org.json.JSONObject(value);
                        if(!(parsed.get("lightStart") instanceof Integer || parsed.get("lightStart") instanceof Long) ||
                            !(parsed.get("darkStart") instanceof Integer || parsed.get("darkStart") instanceof Long))throw new IllegalArgumentException();
                        long light=parsed.getLong("lightStart"),dark=parsed.getLong("darkStart");
                        if(parsed.getInt("version")!=1 || light<0 || light>=1440 || dark<0 || dark>=1440 || light==dark
                            || !Set.of("light","dark","system","scheduled").contains(parsed.getString("theme"))
                            || !Set.of("small","medium","large").contains(parsed.getString("font"))
                            || !parsed.getString("zone").matches("[A-Za-z0-9_+./-]{1,80}"))throw new IllegalArgumentException();
                        boolean previousDocumentation=false;
                        try {previousDocumentation=new org.json.JSONObject(preferences.getString("v1","{}")).optBoolean("documentationScreenshots",false);}
                        catch(org.json.JSONException ignored) { /* Explicit Save may repair malformed local preferences. */ }
                        boolean enabling=parsed.optBoolean("documentationScreenshots",false) && !previousDocumentation;
                        if(enabling && (!debugExplorationBuild() || activity==null || !activity.getActivity().hasWindowFocus()))throw new IllegalStateException();
                        boolean saved=preferences.edit().putString("v1",value).commit();
                        main.post(() -> result.success(saved));
                    }
                } catch(Exception error) {main.post(() -> result.error("appearance_unavailable","Device preferences unavailable.",null));}
            });
            return;
        }
        if(call.method.equals("protectedScreen")) {
            String id=call.argument("id");
            if(id==null||!id.matches("[0-9]{1,20}")){result.error("invalid_scope","Invalid screen scope.",null);return;}
            screenPrivacy.update(
                id, Boolean.TRUE.equals(call.argument("active")) && !"browsing".equals(call.argument("scope")),
                () -> result.success(null),
                () -> result.error("window_unavailable", "Screen protection unavailable.", null)
            );
            return;
        }
        if(biometrics.handle(call,result))return;
        if(ownerPinOutput.handle(context,activity==null?null:activity.getActivity(),call,result))return;
        if(call.method.equals("copyRecoveryCode")){
            try {
                // A foreground user action only; no worker can copy a secret.
                String text=call.argument("text");
                String format=call.argument("format");
                boolean supported=text!=null && (text.matches("[a-f0-9]{64}") ||
                    ("bip39-en-256-v1".equals(format) && text.length()<=256 &&
                     text.matches("[a-z]+(?: [a-z]+){23}")));
                if(activity==null||!activity.getActivity().hasWindowFocus()
                    ||!supported) {
                    throw new IllegalStateException("Clipboard request unavailable");
                }
                ClipData clip=ClipData.newPlainText("Backup recovery code",text);
                PersistableBundle extras=new PersistableBundle();
                // Compatible with minSdk24; Android13+ uses this to hide preview.
                extras.putBoolean("android.content.extra.IS_SENSITIVE",true);
                clip.getDescription().setExtras(extras);
                ClipboardManager clipboard=(ClipboardManager)context.getSystemService(Context.CLIPBOARD_SERVICE);
                clipboard.setPrimaryClip(clip);
                result.success(true);
            } catch(Exception error) {
                result.error("clipboard_unavailable","Could not copy recovery code.",null);
            }
            return;
        }
        if(call.method.equals("btPermissions")){requestBluetoothPermissions(result);return;}
        if(call.method.equals("usbPermission")){
            try{usb.permission(call.argument("device"),Boolean.TRUE.equals(call.argument("retry"))).whenComplete((answer,error)->main.post(()->{
                if(error!=null)result.error("usb_permission_unavailable","USB permission unavailable.",null);else result.success(answer);
            }));}catch(Exception error){result.error("usb_permission_unavailable","USB permission unavailable.",null);}return;
        }
        if(call.method.equals("pickExport")||call.method.equals("pickImport")){
            try{Number max=call.argument("maxBytes");picker.pick(result,call.method.equals("pickExport"),privateFile(call.argument("path")),call.argument("mime"),max==null?null:max.longValue(),call.argument("displayName"));}
            catch(Exception error){result.error("document_path_invalid","Invalid private staging path.",null);}return;
        }
        if(call.method.equals("pauseReportExports")){reportPicker.pause(result);return;}
        if(call.method.equals("pickProductPhoto")){picker.pickProductPhoto(result);return;}
        if(call.method.equals("pickCatalogFile")){picker.pickCatalog(result);return;}
        if(call.method.equals("writeCatalogFile")){
            reportPicker.writeCatalog(result,call.argument("token"),call.argument("bytes"));
            return;
        }
        if(call.method.equals("catalogMappingLoad")||call.method.equals("catalogMappingSave")){
            String key=call.argument("key");
            String mapping=call.argument("mapping");
            if(key==null||!key.matches("[0-9a-f]{64}")||(mapping!=null&&mapping.length()>8192)){
                result.error("catalog_mapping_invalid","Invalid mapping configuration.",null);return;
            }
            var preferences=context.getSharedPreferences("skybee_catalog_mapping",Context.MODE_PRIVATE);
            if(call.method.equals("catalogMappingSave")){
                if(mapping==null){result.error("catalog_mapping_invalid",null,null);return;}
                var saved=preferences.edit();
                if(!preferences.contains(key)&&preferences.getAll().size()>=32){
                    saved.remove(new java.util.TreeSet<>(preferences.getAll().keySet()).first());
                }
                saved.putString(key,mapping).apply();result.success(true);
            }else result.success(preferences.getString(key,null));
            return;
        }
        if(call.method.equals("resumeReportExports")){
            try{reportPicker.resume(call.argument("token"));result.success(true);}
            catch(Exception error){result.error("report_reset_lease_invalid","Invalid report reset lease.",null);}return;
        }
        if(call.method.equals("chooseReportExport")){
            reportPicker.choose(result,call.argument("displayName"),call.argument("mime"),
                    Boolean.TRUE.equals(call.argument("reportPdf")));return;
        }
        if(call.method.equals("cancelReportExport")){reportPicker.cancel(call.argument("token"));result.success(true);return;}
        if(call.method.equals("writeReportBytes")){
            reportPicker.writeReportBytes(result,call.argument("token"),call.argument("bytes"));return;
        }
        if(call.method.equals("writeReportExport")){
            try{reportPicker.write(result,call.argument("token"),privateFile(call.argument("path")));}
            catch(Exception error){result.error("report_path_invalid","Invalid report staging path.",null);}return;
        }
        if(call.method.equals("writeRecoverySheet")){
            reportPicker.writeRecovery(result,call.argument("token"),call.argument("bytes"));
            return;
        }
        if(call.method.equals("openStoreModePdf")){
            recoveryShare.openModeComparison(activity==null?null:activity.getActivity(),
                    call.argument("bytes"),result,call.argument("name"));
            return;
        }
        if(call.method.equals("shareRecoverySheet")){
            recoveryShare.share(activity==null?null:activity.getActivity(),
                    call.argument("bytes"),result);
            return;
        }
        if(call.method.equals("shareOwnerPinRecovery")){
            recoveryShare.share(activity==null?null:activity.getActivity(),
                    call.argument("bytes"),result,"SkyBee-PIN-Recovery.pdf");
            return;
        }
        if(call.method.equals("shareReceiptPdf")){
            recoveryShare.shareReceipt(activity==null?null:activity.getActivity(),
                    call.argument("bytes"),result,call.argument("name"));
            return;
        }
        if(call.method.equals("shareReceiptText")){
            recoveryShare.shareText(activity==null?null:activity.getActivity(),call.argument("text"),result);
            return;
        }
        if(call.method.equals("btDiscover")){
            try{bluetooth.discover().whenComplete((answer,error)->main.post(()->{
                if(error!=null)result.error("bluetooth_failed","Discovery failed.",null);else result.success(answer);
            }));}catch(Exception error){result.error("bluetooth_failed","Bluetooth unavailable, disabled, or permission denied.",null);}return;
        }
        IO.execute(() -> {
            try {
                Object answer = switch (call.method) {
                    case "renderRecoverySheet" -> {
                        byte[] matrix=call.argument("qr");
                        try { yield RecoverySheetPdf.render(call); }
                        finally { if(matrix!=null)Arrays.fill(matrix,(byte)0); }
                    }
                    case "key" -> { synchronized (SECRETS) { yield readKey(call.argument("name"), Boolean.TRUE.equals(call.argument("create"))); } }
                    case "saveSecret" -> { synchronized (SECRETS) { writeSecret(call.argument("name"), call.argument("secret")); } yield true; }
                    case "removeSecret" -> { synchronized (SECRETS) { removeSecret(call.argument("name")); } yield true; }
                    case "clearResetUploadSessions" -> { synchronized (SECRETS) { clearResetUploadSessions(call.argument("prefix")); } yield true; }
                    case "securityInfo" -> { synchronized (SECRETS) { yield securityInfo(); } }
                    case "acquire" -> acquire(call.argument("name"));
                    case "tryAcquire" -> tryAcquire(call.argument("name"));
                    case "backupClock" -> Map.of(
                        "elapsed", android.os.SystemClock.elapsedRealtime(),
                        "boot", android.provider.Settings.Global.getInt(
                            context.getContentResolver(), android.provider.Settings.Global.BOOT_COUNT, -1));
                    case "maintenanceConditions" -> {
                        android.os.PowerManager power=(android.os.PowerManager)context.getSystemService(Context.POWER_SERVICE);
                        android.os.BatteryManager battery=(android.os.BatteryManager)context.getSystemService(Context.BATTERY_SERVICE);
                        yield Map.of("idle",!power.isInteractive(),"charging",battery.isCharging());
                    }
                    case "release" -> { release(call.argument("token")); yield true; }
                    case "cryptFile" -> { crypt(call); yield true; }
                    case "packArchive" -> {
                        Map<String,String> entries=call.argument("files"); Map<String,File> files=new LinkedHashMap<>();
                        for(Map.Entry<String,String> entry:entries.entrySet()) files.put(entry.getKey(),privateFile(entry.getValue()));
                        PortableArchive.pack(privateFile(call.argument("output")),call.argument("key"),call.argument("manifest"),files,call.argument("codeB"));
                        yield true;
                    }
                    case "unpackArchive" -> {
                        Number budget=call.argument("budget");
                        File dir=privateFile(call.argument("output"));
                        if(budget.longValue()>dir.getParentFile().getUsableSpace()-16777216) throw new IOException("Insufficient extraction space");
                        PortableArchive.unpack(privateFile(call.argument("input")),dir,call.argument("key"),budget.longValue(),call.argument("codeB"));
                        yield true;
                    }
                    case "freeBytes" -> privateFile(call.argument("path")).getUsableSpace();
                    case "googlePlayServicesEnabled" -> {
                        try {
                            yield context.getPackageManager()
                                .getApplicationInfo("com.google.android.gms", 0).enabled;
                        } catch (android.content.pm.PackageManager.NameNotFoundException ignored) {
                            yield false;
                        }
                    }
                    case "syncDirectory" -> {
                        File directory=privateFile(call.argument("path"));
                        if(!directory.isDirectory())throw new IOException("Not a private directory");
                        syncPrivateDirectory(directory);yield true;
                    }
                    case "btPaired" -> bluetooth.paired();
                    case "btStatus" -> printerStatus(false);
                    case "btCancelDiscovery" -> {bluetooth.finishDiscovery(true,false);yield true;}
                    case "btPair" -> bluetooth.pair(call.argument("device"));
                    case "usbDevices" -> usb.devices();
                    case "usbStatus" -> printerStatus(true);
                    case "usbIdentity" -> usb.identity(call.argument("device"));
                    case "usbConnect" -> {connectPrinter(call.argument("device"));yield true;}
                    case "printerConnect" -> {connectPrinter(call.argument("device"));yield true;}
                    case "btConnect" -> {connectPrinter(call.argument("device"));yield true;}
                    case "printerWrite" -> {
                        byte[] bytes=call.argument("bytes");
                        try{
                            if("usb".equals(activePrinter))usb.write(bytes);
                            else if("bluetooth".equals(activePrinter))bluetooth.write(bytes);
                            else throw new IOException("Printer not connected");
                        }finally{if(bytes!=null)Arrays.fill(bytes,(byte)0);}
                        yield true;
                    }
                    case "btWrite" -> {
                        byte[] bytes=call.argument("bytes");
                        try{bluetooth.write(bytes);}
                        finally{if(bytes!=null)Arrays.fill(bytes,(byte)0);}
                        yield true;
                    }
                    case "printerFinish" -> {
                        if("bluetooth".equals(activePrinter))bluetooth.finish();
                        else if(!"usb".equals(activePrinter)||!Boolean.TRUE.equals(usb.status().get("connected")))throw new IOException("Printer not connected");
                        yield true;
                    }
                    case "printerDisconnect", "btDisconnect" -> {
                        activePrinter=null;
                        try { usb.disconnect();bluetooth.disconnect(); }
                        finally { printerChanged(); }
                        yield true;
                    }
                    default -> null;
                };
                if (answer == null && !call.method.equals("tryAcquire")) main.post(result::notImplemented);
                else main.post(() -> result.success(answer));
            } catch (Exception error) {
                if (Set.of("printerWrite","btWrite","printerFinish").contains(call.method)) printerChanged();
                String code = error instanceof IOException && error.getMessage()!=null && error.getMessage().matches("usb_[a-z_]{1,40}") ? error.getMessage() : error instanceof FileNotFoundException ? "key_missing" :
                    error instanceof GeneralSecurityException ? "authentication_failed" : "platform_io_failed";
                main.post(() -> result.error(code, "Secure operation failed; existing data retained.", null));
            }
        });
    }
    /** An invalidation event contains neither device identities nor receipts. */
    /** True when handled, including when the device preference suppresses output. */
    private boolean playBackupPulse() {
        if (activity == null || !activity.getActivity().hasWindowFocus()) return true;
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return false;
        try {
            if (Settings.System.getInt(context.getContentResolver(),
                    Settings.System.HAPTIC_FEEDBACK_ENABLED, 1) == 0) return true;
            VibratorManager manager = context.getSystemService(VibratorManager.class);
            if (manager == null) return false;
            var vibrator = manager.getDefaultVibrator();
            if (!vibrator.hasVibrator() || !vibrator.hasAmplitudeControl()) return false;
            // Slightly extend the cue at low amplitude as one touch effect.
            vibrator.vibrate(VibrationEffect.createOneShot(72, 96),
                    VibrationAttributes.createForUsage(VibrationAttributes.USAGE_TOUCH));
            return true;
        } catch (RuntimeException unavailable) {
            return false;
        }
    }

    private void printerChanged() {
        main.post(() -> { if (printerEventSink!=null) printerEventSink.success(true); });
    }
    private Map<String,Object> printerStatus(boolean useUsb) {
        String target=connectingPrinter;
        Map<String,Object> status=useUsb?usb.status():bluetooth.status();
        if (target!=null && target.startsWith("usb:")==useUsb) {
            status=new HashMap<>(status);
            status.put("connectingDevice",target);
        }
        return status;
    }
    private void connectPrinter(String device) throws Exception {
        activePrinter=null;
        boolean useUsb=device!=null&&device.startsWith("usb:");
        if (!useUsb && (device==null||!device.matches("(?i)([0-9a-f]{2}:){5}[0-9a-f]{2}"))) {
            throw new IOException("Invalid printer identity");
        }
        connectingPrinter=device;
        printerChanged();
        try {
            if(useUsb) {
                bluetooth.disconnect();usb.connect(device);activePrinter="usb";
            } else {
                usb.disconnect();bluetooth.connect(device);activePrinter="bluetooth";
            }
        } finally {
            connectingPrinter=null;
            printerChanged();
        }
    }
    private void requestBluetoothPermissions(MethodChannel.Result result){
        String[] required=Build.VERSION.SDK_INT>=31?new String[]{Manifest.permission.BLUETOOTH_SCAN,Manifest.permission.BLUETOOTH_CONNECT}:
            new String[]{Manifest.permission.ACCESS_FINE_LOCATION};
        boolean granted=true;for(String permission:required)if(context.checkSelfPermission(permission)!=PackageManager.PERMISSION_GRANTED)granted=false;
        if(granted){result.success(true);return;}
        if(activity==null||permissionResult!=null){result.error("permission_unavailable","Foreground permission request required.",null);return;}
        // Android may still pause/resume the activity when a denied request is
        // immediately rejected. Repeating it after PIN entry therefore loops.
        // Keep prompt history outside the portable DB; permission recovery is an
        // explicit user action in Android settings, never a remembered PIN.
        var history=context.getSharedPreferences("kasir_printer_permissions",Context.MODE_PRIVATE);
        String key=Build.VERSION.SDK_INT>=31?"nearby_requested":"location_requested";
        try {
            BluetoothPermissionGate.request(new BluetoothPermissionGate.State(){
                public boolean granted(){
                    for(String permission:required)if(context.checkSelfPermission(permission)!=PackageManager.PERMISSION_GRANTED)return false;
                    return true;
                }
                public boolean requested(){return history.getBoolean(key,false);}
                public void rememberRequest(){
                    if(!history.edit().putBoolean(key,true).commit())throw new IllegalStateException("Permission history unavailable");
                }
            },()->{
                permissionResult=result;
                activity.getActivity().requestPermissions(required,59306);
            },result::success);
        } catch(Exception error){
            if(permissionResult==result)permissionResult=null;
            result.error("permission_unavailable","Permission request unavailable; use Android app settings.",null);
        }
    }
    @Override public boolean onRequestPermissionsResult(int request,String[] permissions,int[] results){
        if (wifiDirect.onPermissionResult(request)) return true;
        if(request!=59306||permissionResult==null)return false;
        boolean granted=results.length>0;for(int r:results)granted&=r==PackageManager.PERMISSION_GRANTED;
        permissionResult.success(granted);permissionResult=null;return true;
    }
    @Override public boolean onActivityResult(int request,int code,Intent data){return reportPicker.result(request,code,data)||picker.result(request,code,data);}
    private boolean debugExplorationBuild() {
        return context.getPackageName().equals("com.example.kasir_app.skybee") &&
            (context.getApplicationInfo().flags & android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE)!=0;
    }
    @Override public void onAttachedToActivity(ActivityPluginBinding binding){activity=binding;screenPrivacy.attach(binding.getActivity());picker.attach(binding.getActivity());reportPicker.attach(binding.getActivity());biometrics.attach(binding.getActivity());usb.attach(binding.getActivity());binding.addActivityResultListener(this);binding.addRequestPermissionsResultListener(this);
        binding.getActivity().getWindow().getDecorView().getViewTreeObserver()
                .addOnWindowFocusChangeListener(recoveryClipboardFocus);
    }
    @Override public void onDetachedFromActivityForConfigChanges(){detachActivity();}
    @Override public void onReattachedToActivityForConfigChanges(ActivityPluginBinding binding){onAttachedToActivity(binding);}
    @Override public void onDetachedFromActivity(){detachActivity();}
    private void detachActivity(){screenPrivacy.detach();wifiDirect.detachActivity();biometrics.detach();usb.detach();if(activity!=null){activity.removeActivityResultListener(this);activity.removeRequestPermissionsResultListener(this);
        activity.getActivity().getWindow().getDecorView().getViewTreeObserver()
                .removeOnWindowFocusChangeListener(recoveryClipboardFocus);
    }activity=null;picker.detach();reportPicker.detach();if(permissionResult!=null){permissionResult.error("permission_interrupted","Permission request interrupted.",null);permissionResult=null;}}
    private File privateFile(String path) throws IOException {
        File file = new File(path).getCanonicalFile();
        String root = context.getDataDir().getCanonicalPath() + File.separator;
        if (!file.getPath().startsWith(root)) throw new IOException("Outside application storage");
        return file;
    }
    private synchronized SecretKey wrappingKey() throws GeneralSecurityException, IOException {
        KeyStore store = KeyStore.getInstance("AndroidKeyStore"); store.load(null);
        if (store.containsAlias(ALIAS)) return (SecretKey) store.getKey(ALIAS, null);
        // A lost wrapping key must never be replaced if wrapped secrets remain.
        File[] existing = context.getNoBackupFilesDir().listFiles((dir, name) -> name.startsWith("secret-"));
        if (existing != null && existing.length != 0) throw new GeneralSecurityException("Keystore key missing");
        KeyGenerator generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore");
        generator.init(new KeyGenParameterSpec.Builder(ALIAS,
            KeyProperties.PURPOSE_ENCRYPT | KeyProperties.PURPOSE_DECRYPT)
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256).build());
        return generator.generateKey();
    }
    private AtomicFile secretFile(String name) throws IOException {
        if (name == null || !name.matches("[a-zA-Z0-9_.-]{1,96}")) throw new IOException("Invalid key name");
        return new AtomicFile(new File(context.getNoBackupFilesDir(), "secret-" + name));
    }
    private static void syncPrivateDirectory(File directory) throws Exception {
        java.io.FileDescriptor fd=android.system.Os.open(directory.getPath(),android.system.OsConstants.O_RDONLY,0);
        try{android.system.Os.fsync(fd);}finally{android.system.Os.close(fd);}
    }
    private void removeSecret(String name) throws Exception {
        AtomicFile file=secretFile(name);file.delete();
        File base=file.getBaseFile();
        if(base.exists()||new File(base+".bak").exists()||new File(base+".new").exists()){
            throw new IOException("Wrapped secret removal incomplete");
        }
        syncPrivateDirectory(context.getNoBackupFilesDir());
    }
    private void clearResetUploadSessions(String prefix) throws Exception {
        boolean fixture=context.getPackageName().endsWith(".integration");
        if(prefix==null||!(prefix.equals("drive-session-")||fixture&&prefix.matches("test-m51-[0-9]{10,20}-drive-session-")))throw new IOException("Invalid reset scope");
        String pattern="secret-"+java.util.regex.Pattern.quote(prefix)+"[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}(?:[.]bak|[.]new)?";
        File[] files=context.getNoBackupFilesDir().listFiles();if(files==null)throw new IOException("Reset storage unavailable");
        Set<String> aliases=new HashSet<>();
        for(File file:files){if(file.getName().matches(pattern))aliases.add(file.getName().substring(7).replaceFirst("[.](bak|new)$",""));}
        for(String alias:aliases)removeSecret(alias);
    }
    private synchronized void writeSecret(String name, String value) throws Exception {
        AtomicFile file = secretFile(name);
        Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
        cipher.init(Cipher.ENCRYPT_MODE, wrappingKey());
        cipher.updateAAD(("kasir-wrapped-v1:"+name).getBytes(StandardCharsets.UTF_8));
        byte[] encrypted = cipher.doFinal(value.getBytes(StandardCharsets.UTF_8));
        FileOutputStream out = file.startWrite();
        try { out.write(0xA1);out.write(cipher.getIV().length); out.write(cipher.getIV()); out.write(encrypted); file.finishWrite(out); }
        catch (Exception error) { file.failWrite(out); throw error; }
        // A rotation journal may refer to this alias immediately. Persist the
        // directory rename as well as AtomicFile's flushed encrypted contents.
        syncPrivateDirectory(context.getNoBackupFilesDir());
    }
    private synchronized String readKey(String name, boolean create) throws Exception {
        AtomicFile file = secretFile(name);
        if (!file.getBaseFile().exists() && !new File(file.getBaseFile() + ".bak").exists()) {
            if (!create) throw new FileNotFoundException("Key missing");
            byte[] bytes = new byte[32]; new SecureRandom().nextBytes(bytes);
            StringBuilder hex = new StringBuilder();
            for (byte b : bytes) hex.append(String.format(Locale.ROOT, "%02x", b & 255));
            writeSecret(name, hex.toString()); Arrays.fill(bytes, (byte) 0);
        }
        byte[] contents = file.readFully();
        boolean modern=(contents[0]&255)==0xA1;
        int start=modern?2:1;
        int n = contents[start-1] & 255;
        if (n != 12 || contents.length < n + start+16) throw new GeneralSecurityException("Wrapped key damaged");
        Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
        cipher.init(Cipher.DECRYPT_MODE, wrappingKey(), new GCMParameterSpec(128, Arrays.copyOfRange(contents, start, n+start)));
        if(modern)cipher.updateAAD(("kasir-wrapped-v1:"+name).getBytes(StandardCharsets.UTF_8));
        String value=new String(cipher.doFinal(contents,n+start,contents.length-n-start),StandardCharsets.UTF_8);
        // Version 0 exists only in early M5 isolated tests. Preserve its key
        // exactly while upgrading the authenticated name binding in-place.
        if(!modern)writeSecret(name,value);
        return value;
    }
    private Map<String,Object> securityInfo() throws Exception {
        SecretKeyFactory factory = SecretKeyFactory.getInstance("AES", "AndroidKeyStore");
        KeyInfo info = (KeyInfo) factory.getKeySpec(wrappingKey(), KeyInfo.class);
        return Map.of("insideSecureHardware", info.isInsideSecureHardware(), "algorithm", "AES-256-GCM",
            "userAuthenticationRequired", info.isUserAuthenticationRequired());
    }
    private String acquire(String requested) throws Exception {
        String name=requested==null?"database":requested;
        if(!name.matches("[a-z-]{1,32}"))throw new IOException("Invalid lease name");
        Semaphore gate=GATES.computeIfAbsent(name,ignored->new Semaphore(1,true));
        if (!gate.tryAcquire(90, TimeUnit.SECONDS)) throw new IOException("Database maintenance busy");
        RandomAccessFile file = null;
        try {
            file = new RandomAccessFile(new File(context.getNoBackupFilesDir(), name+".gate"), "rw");
            FileLock lock = file.getChannel().lock();
            String token = UUID.randomUUID().toString(); LEASES.put(token, new Lease(file, lock,gate)); owned.add(token);
            return token;
        } catch (Exception error) { if (file != null) file.close(); gate.release(); throw error; }
    }
    private void release(String token) throws Exception {
        if (!owned.remove(token)) throw new IOException("Lease ownership mismatch");
        Lease lease = LEASES.remove(token);
        try { lease.lock.release(); lease.file.close(); } finally { lease.gate.release(); }
    }
    /** No waiting: an occupied local semaphore OR cross-process lock skips. */
    private String tryAcquire(String name) throws Exception {
        if(name==null||!name.matches("[a-z-]{1,32}"))throw new IOException("Invalid lease name");
        Semaphore gate=GATES.computeIfAbsent(name,ignored->new Semaphore(1,true));
        if(!gate.tryAcquire())return null;
        RandomAccessFile file=null;boolean leased=false;
        try{
            file=new RandomAccessFile(new File(context.getNoBackupFilesDir(),name+".gate"),"rw");
            FileLock lock;
            try{lock=file.getChannel().tryLock();}catch(java.nio.channels.OverlappingFileLockException busy){return null;}
            if(lock==null)return null;
            String token=UUID.randomUUID().toString();LEASES.put(token,new Lease(file,lock,gate));owned.add(token);leased=true;return token;
        }finally{if(!leased){if(file!=null)file.close();gate.release();}}
    }
    private void crypt(MethodCall call) throws Exception {
        File input = privateFile(call.argument("input")), output = privateFile(call.argument("output"));
        if (input.equals(output) || output.exists()) throw new IOException("Staging output already exists");
        String key = call.argument("key");
        if (key == null || !key.matches("[0-9a-fA-F]{64}")) throw new GeneralSecurityException("Invalid recovery code");
        byte[] bytes = new byte[32];
        for (int i=0; i<32; i++) bytes[i] = (byte)Integer.parseInt(key.substring(i*2,i*2+2),16);
        AesGcmHkdfStreaming primitive = new AesGcmHkdfStreaming(bytes, "HmacSha256", 32, 65536, 0);
        Arrays.fill(bytes, (byte) 0);
        byte[] aad = "kasir-portable-backup-v1".getBytes(StandardCharsets.UTF_8);
        boolean decrypt = Boolean.TRUE.equals(call.argument("decrypt"));
        try (InputStream source = new BufferedInputStream(new FileInputStream(input));
             FileOutputStream targetFile = new FileOutputStream(output)) {
            if (decrypt) {
                try (InputStream plaintext = primitive.newDecryptingStream(source, aad)) { copy(plaintext, targetFile); }
                targetFile.getFD().sync();
            } else {
                try (OutputStream encrypted = primitive.newEncryptingStream(targetFile, aad)) {
                    copy(source, encrypted); encrypted.flush();
                    // close writes the authenticated final segment; sync after
                    // close using a separate descriptor below.
                }
            }
        } catch (Exception error) { output.delete(); throw error; }
        try (RandomAccessFile file = new RandomAccessFile(output, "rw")) { file.getFD().sync(); }
    }
    private static void copy(InputStream source, OutputStream target) throws IOException {
        byte[] buffer = new byte[65536]; int count;
        while ((count=source.read(buffer)) != -1) target.write(buffer,0,count);
        Arrays.fill(buffer,(byte)0);
    }
}
