package com.example.kasir_platform;

import android.Manifest;
import android.app.Activity;
import android.content.Context;
import android.content.pm.PackageManager;
import android.location.LocationManager;
import android.net.wifi.WifiManager;
import android.net.wifi.WpsInfo;
import android.net.wifi.p2p.WifiP2pConfig;
import android.net.wifi.p2p.WifiP2pDevice;
import android.net.wifi.p2p.WifiP2pManager;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import java.net.Inet4Address;
import java.net.InetAddress;
import java.net.InterfaceAddress;
import java.net.NetworkInterface;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.Map;

/** One engine-owned P2P session. Group topology comes from public Android APIs. */
final class WifiDirectBridge {
    private static final int PERMISSION_REQUEST = 59307;
    private final Context context;
    private final WifiP2pManager manager;
    private final Handler main = new Handler(Looper.getMainLooper());
    private WifiP2pManager.Channel channel;
    private MethodChannel.Result permission;
    private MethodChannel.Result closeResult;
    private String session, groupIdentity, selectedPeer;
    private boolean host, initiated, closing;
    private int revision;

    WifiDirectBridge(Context context) {
        this.context = context;
        manager = (WifiP2pManager) context.getSystemService(Context.WIFI_P2P_SERVICE);
    }

    private String readiness() {
        if (manager == null || !context.getPackageManager().hasSystemFeature(PackageManager.FEATURE_WIFI_DIRECT)) return "m55DirectUnsupported";
        WifiManager wifi = (WifiManager) context.getSystemService(Context.WIFI_SERVICE);
        if (wifi == null || !wifi.isWifiEnabled()) return "m55DirectWifiOff";
        if (context.checkSelfPermission(requiredPermission()) != PackageManager.PERMISSION_GRANTED) return "m55DirectPermission";
        LocationManager location = (LocationManager) context.getSystemService(Context.LOCATION_SERVICE);
        if (location == null || (Build.VERSION.SDK_INT >= 28
                ? !location.isLocationEnabled()
                : !(location.isProviderEnabled(LocationManager.GPS_PROVIDER)
                    || location.isProviderEnabled(LocationManager.NETWORK_PROVIDER)))) return "m55DirectLocation";
        return null;
    }

    private String requiredPermission() {
        return Build.VERSION.SDK_INT >= 33 ? Manifest.permission.NEARBY_WIFI_DEVICES : Manifest.permission.ACCESS_FINE_LOCATION;
    }

    private void fail(MethodChannel.Result result, String code) {
        result.error(code, null, null);
    }

    private boolean current(int ticket, MethodChannel.Result result) {
        if (ticket == revision && !closing) return true;
        fail(result, "m55DirectDisconnected");
        return false;
    }

    private WifiP2pManager.ActionListener action(MethodChannel.Result result, int ticket) {
        return new WifiP2pManager.ActionListener() {
            @Override public void onSuccess() { if (current(ticket, result)) result.success(true); }
            @Override public void onFailure(int reason) {
                if (current(ticket, result)) fail(result, reason == WifiP2pManager.P2P_UNSUPPORTED
                        ? "m55DirectUnsupported" : "m55DirectFailed");
            }
        };
    }

    boolean onPermissionResult(int request) {
        if (request != PERMISSION_REQUEST || permission == null) return false;
        MethodChannel.Result result = permission;
        permission = null;
        result.success(context.checkSelfPermission(requiredPermission()) == PackageManager.PERMISSION_GRANTED);
        return true;
    }

    void detachActivity() {
        if (permission != null) {
            fail(permission, "m55DirectPermission");
            permission = null;
        }
    }

    void call(MethodCall call, Activity activity, MethodChannel.Result result) {
        String id = call.argument("session");
        if (call.method.equals("wifiDirectClose")) {
            if (id != null && id.equals(session) && closeResult == null) {
                closeResult = result;
                close();
            } else result.success(null);
            return;
        }
        String problem = readiness();
        if (call.method.equals("wifiDirectPermission") && "m55DirectPermission".equals(problem)) {
            if (activity == null || permission != null) { fail(result, problem); return; }
            permission = result;
            String[] requested = Build.VERSION.SDK_INT >= 31 && Build.VERSION.SDK_INT < 33
                    ? new String[]{Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION}
                    : new String[]{requiredPermission()};
            try { activity.requestPermissions(requested, PERMISSION_REQUEST); }
            catch (RuntimeException error) { detachActivity(); }
            return;
        }
        if (problem != null) { fail(result, problem); return; }
        if (call.method.equals("wifiDirectPermission")) { result.success(true); return; }
        if (closing || id == null || !id.matches("[a-f0-9]{64}")) { fail(result, "m55DirectBusy"); return; }
        try {
            if (call.method.equals("wifiDirectBegin")) {
                if (session != null) { fail(result, "m55DirectBusy"); return; }
                int ticket = ++revision;
                session = id;
                host = Boolean.TRUE.equals(call.argument("host"));
                channel = manager.initialize(context, Looper.getMainLooper(), () -> {
                    if (session != null && id.equals(session)) clear();
                });
                if (channel == null) { clear(); fail(result, "m55DirectFailed"); return; }
                manager.requestGroupInfo(channel, existing -> {
                    if (!current(ticket, result)) return;
                    if (existing != null) { clear(); fail(result, "m55DirectBusy"); return; }
                    try {
                        if (host) {
                            initiated = true;
                            manager.createGroup(channel, action(result, ticket));
                        } else manager.discoverPeers(channel, action(result, ticket));
                    } catch (RuntimeException error) { close(); fail(result, "m55DirectFailed"); }
                });
                return;
            }
            if (!id.equals(session) || channel == null) { fail(result, "m55DirectDisconnected"); return; }
            int ticket = revision;
            switch (call.method) {
                case "wifiDirectPeers":
                    if (host || initiated) { fail(result, "m55DirectBusy"); return; }
                    manager.requestPeers(channel, list -> {
                        if (!current(ticket, result)) return;
                        var peers = new ArrayList<Map<String, String>>();
                        for (WifiP2pDevice peer : list.getDeviceList()) {
                            if (peers.size() == 40) break;
                            if (peer.deviceAddress == null || peer.deviceAddress.equals("02:00:00:00:00:00")) continue;
                            peers.add(Map.of("id", peer.deviceAddress, "name", peer.deviceName == null ? "" : peer.deviceName));
                        }
                        result.success(peers);
                    });
                    return;
                case "wifiDirectConnect":
                    String peer = call.argument("peer");
                    if (host || initiated || peer == null || !peer.matches("(?i)([0-9a-f]{2}:){5}[0-9a-f]{2}")) {
                        fail(result, "m55DirectBusy"); return;
                    }
                    manager.requestPeers(channel, list -> {
                        if (!current(ticket, result)) return;
                        boolean found = list.getDeviceList().stream().anyMatch(candidate -> peer.equals(candidate.deviceAddress));
                        if (!found || initiated) { fail(result, "m55DirectFailed"); return; }
                        initiated = true;
                        selectedPeer = peer;
                        WifiP2pConfig config = new WifiP2pConfig();
                        config.deviceAddress = peer;
                        config.groupOwnerIntent = 0;
                        config.wps.setup = WpsInfo.PBC;
                        try { manager.connect(channel, config, action(result, ticket)); }
                        catch (RuntimeException error) { close(); fail(result, "m55DirectFailed"); }
                    });
                    return;
                case "wifiDirectPath":
                    if (!initiated) { result.success(null); return; }
                    manager.requestConnectionInfo(channel, info -> {
                        if (!current(ticket, result)) return;
                        if (info == null || !info.groupFormed) { result.success(null); return; }
                        try {
                            manager.requestGroupInfo(channel, group -> {
                                if (!current(ticket, result)) return;
                                if (group == null) { result.success(null); return; }
                                String identity = group.getInterface() + "\n" + group.getNetworkName();
                                WifiP2pDevice owner = group.getOwner();
                                if (host != info.isGroupOwner || host != group.isGroupOwner()
                                        || (!host && (owner == null || !selectedPeer.equalsIgnoreCase(owner.deviceAddress)))
                                        || (groupIdentity != null && !groupIdentity.equals(identity))) {
                                    fail(result, "m55DirectWrongOwner"); return;
                                }
                                groupIdentity = identity;
                                Map<String, Object> verified = path(group.getInterface(), host, info.groupOwnerAddress);
                                if (verified != null && owner != null && owner.deviceName != null) {
                                    verified.put("ownerName", owner.deviceName);
                                }
                                result.success(verified);
                            });
                        } catch (RuntimeException error) { fail(result, "m55DirectFailed"); }
                    });
                    return;
                default: result.notImplemented();
            }
        } catch (RuntimeException error) {
            close();
            fail(result, "m55DirectFailed");
        }
    }

    private static int ipv4(InetAddress address) {
        int value = 0;
        for (byte b : address.getAddress()) value = (value << 8) | (b & 255);
        return value;
    }

    /** Use the interface reported by Android. Reject a competing on-link route
     * so a bound socket cannot silently reach the owner via infrastructure Wi-Fi. */
    private Map<String, Object> path(String name, boolean owner, InetAddress endpoint) {
        try {
            NetworkInterface iface = NetworkInterface.getByName(name);
            if (iface == null || !iface.isUp()) return null;
            var addresses = new ArrayList<InterfaceAddress>();
            for (InterfaceAddress address : iface.getInterfaceAddresses()) {
                if (address.getAddress() instanceof Inet4Address && address.getAddress().isSiteLocalAddress()) addresses.add(address);
            }
            if (addresses.size() != 1) return null;
            InterfaceAddress link = addresses.get(0);
            InetAddress local = link.getAddress();
            InetAddress target = owner ? local : endpoint;
            int prefix = link.getNetworkPrefixLength();
            if (!(target instanceof Inet4Address) || prefix < 1 || prefix > 30 || (!owner && local.equals(target))) return null;
            int mask = -1 << (32 - prefix);
            if ((ipv4(local) & mask) != (ipv4(target) & mask)) return null;
            for (NetworkInterface other : Collections.list(NetworkInterface.getNetworkInterfaces())) {
                if (other.equals(iface) || !other.isUp()) continue;
                for (InterfaceAddress address : other.getInterfaceAddresses()) {
                    int bits = address.getNetworkPrefixLength();
                    if (!(address.getAddress() instanceof Inet4Address) || bits < 1 || bits > 32) continue;
                    int overlap = -1 << (32 - Math.min(bits, prefix));
                    if ((ipv4(local) & overlap) == (ipv4(address.getAddress()) & overlap)) return null;
                }
            }
            Map<String, Object> value = new HashMap<>();
            value.put("local", local.getHostAddress());
            value.put("owner", target.getHostAddress());
            value.put("prefix", prefix);
            value.put("interface", name);
            value.put("group", groupIdentity);
            return value;
        } catch (Exception error) { return null; }
    }

    void close() {
        if (channel == null || closing) return;
        closing = true;
        int ticket = ++revision;
        WifiP2pManager.Channel opened = channel;
        String identity = groupIdentity;
        String peer = selectedPeer;
        boolean wasHost = host;
        main.postDelayed(() -> { if (ticket == revision) clear(); }, 5000);
        try {
            manager.stopPeerDiscovery(opened, null);
            if (!initiated) { clear(); return; }
            manager.cancelConnect(opened, null);
            manager.requestGroupInfo(opened, group -> {
                if (ticket != revision) return;
                if (group == null || wasHost != group.isGroupOwner()
                        || (identity != null && !identity.equals(group.getInterface() + "\n" + group.getNetworkName()))
                        || (!wasHost && (group.getOwner() == null || !peer.equalsIgnoreCase(group.getOwner().deviceAddress)))) {
                    clear(); return;
                }
                try {
                    manager.removeGroup(opened, new WifiP2pManager.ActionListener() {
                        @Override public void onSuccess() { if (ticket == revision) clear(); }
                        @Override public void onFailure(int reason) { if (ticket == revision) clear(); }
                    });
                } catch (RuntimeException error) { clear(); }
            });
        } catch (RuntimeException error) { clear(); }
    }

    private void clear() {
        revision++;
        WifiP2pManager.Channel opened = channel;
        channel = null;
        session = null;
        groupIdentity = null;
        selectedPeer = null;
        initiated = false;
        closing = false;
        if (opened != null && Build.VERSION.SDK_INT >= 27) opened.close();
        if (closeResult != null) {
            closeResult.success(null);
            closeResult = null;
        }
    }
}
