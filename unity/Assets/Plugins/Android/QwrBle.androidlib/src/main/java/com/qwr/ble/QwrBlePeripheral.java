package com.qwr.ble;

import android.Manifest;
import android.annotation.SuppressLint;
import android.app.Activity;
import android.bluetooth.BluetoothAdapter;
import android.bluetooth.BluetoothDevice;
import android.bluetooth.BluetoothGatt;
import android.bluetooth.BluetoothGattCharacteristic;
import android.bluetooth.BluetoothGattDescriptor;
import android.bluetooth.BluetoothGattServer;
import android.bluetooth.BluetoothGattServerCallback;
import android.bluetooth.BluetoothGattService;
import android.bluetooth.BluetoothProfile;
import android.bluetooth.BluetoothManager;
import android.bluetooth.le.AdvertiseCallback;
import android.bluetooth.le.AdvertiseData;
import android.bluetooth.le.AdvertiseSettings;
import android.bluetooth.le.BluetoothLeAdvertiser;
import android.content.Context;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.ParcelUuid;
import android.util.Log;

import java.nio.charset.StandardCharsets;
import java.util.concurrent.ConcurrentLinkedQueue;
import java.util.UUID;

public final class QwrBlePeripheral {
    public static final String SERVICE_UUID = "f36a4f6d-8b70-4f7a-9d9f-5b7b2f1b9a10";
    public static final String COMMAND_CHARACTERISTIC_UUID = "96c4c447-0d7d-4f64-89f4-e4837f973f08";
    public static final String STATE_CHARACTERISTIC_UUID = "d1fa9f8f-39d2-4625-92a3-8888f855ec35";
    public static final String MAP_CHARACTERISTIC_UUID = "c7153b8f-2f74-4a10-9367-41b2b72ddf6d";
    private static final UUID CLIENT_CONFIG_DESCRIPTOR_UUID =
            UUID.fromString("00002902-0000-1000-8000-00805f9b34fb");

    private static final String TAG = "QwrBlePeripheral";

    private static BluetoothGattServer gattServer;
    private static BluetoothLeAdvertiser advertiser;
    private static BluetoothGattCharacteristic stateCharacteristic;
    private static BluetoothDevice connectedDevice;
    private static boolean stateNotificationsEnabled;
    private static final ConcurrentLinkedQueue<String> incomingMessages =
            new ConcurrentLinkedQueue<>();
    private static String lastStatus = "Idle";
    private static String latestStateJson = "{}";
    private static String latestMapJson = "{\"w\":20,\"h\":20,\"o\":[]}";

    private QwrBlePeripheral() {
    }

    public static void start(Context context) {
        if (!hasBlePermissions(context)) {
            requestBlePermissions(context);
            setStatus("Missing Android BLE advertise/connect permissions.");
            return;
        }

        try {
            startGattServer(context);
            startAdvertising(context);
            setStatus("QWR BLE peripheral started.");
        } catch (Exception exception) {
            setStatus("Failed to start QWR BLE peripheral: " + exception.getMessage());
            Log.e(TAG, lastStatus, exception);
        }
    }

    public static void stop() {
        try {
            if (advertiser != null) {
                advertiser.stopAdvertising(advertiseCallback);
                advertiser = null;
            }

            if (gattServer != null) {
                gattServer.close();
                gattServer = null;
            }

            stateCharacteristic = null;
            connectedDevice = null;
            stateNotificationsEnabled = false;
            incomingMessages.clear();
        } catch (Exception exception) {
            Log.e(TAG, "Failed to stop QWR BLE peripheral.", exception);
        }
    }

    public static String pollMessage() {
        return incomingMessages.poll();
    }

    public static String getLastStatus() {
        return lastStatus;
    }

    @SuppressLint("MissingPermission")
    public static void updateState(String stateJson) {
        latestStateJson = stateJson == null ? "{}" : stateJson;

        if (stateCharacteristic == null ||
                gattServer == null ||
                connectedDevice == null ||
                !stateNotificationsEnabled) {
            return;
        }

        stateCharacteristic.setValue(latestStateJson.getBytes(StandardCharsets.UTF_8));
        boolean notified =
                gattServer.notifyCharacteristicChanged(connectedDevice, stateCharacteristic, false);
        if (!notified) {
            Log.w(TAG, "State notification was not accepted by Android BLE stack.");
        }
    }

    public static void updateMap(String mapJson) {
        latestMapJson = mapJson == null ? "{\"w\":20,\"h\":20,\"o\":[]}" : mapJson;
    }

    @SuppressLint("MissingPermission")
    private static void startGattServer(Context context) {
        BluetoothManager bluetoothManager =
                (BluetoothManager) context.getSystemService(Context.BLUETOOTH_SERVICE);

        if (bluetoothManager == null) {
            throw new IllegalStateException("BluetoothManager unavailable.");
        }

        if (gattServer != null) {
            gattServer.close();
        }

        gattServer = bluetoothManager.openGattServer(context, gattCallback);

        BluetoothGattService service = new BluetoothGattService(
                UUID.fromString(SERVICE_UUID),
                BluetoothGattService.SERVICE_TYPE_PRIMARY);

        BluetoothGattCharacteristic commandCharacteristic =
                new BluetoothGattCharacteristic(
                        UUID.fromString(COMMAND_CHARACTERISTIC_UUID),
                        BluetoothGattCharacteristic.PROPERTY_WRITE |
                                BluetoothGattCharacteristic.PROPERTY_WRITE_NO_RESPONSE,
                        BluetoothGattCharacteristic.PERMISSION_WRITE);

        stateCharacteristic =
                new BluetoothGattCharacteristic(
                        UUID.fromString(STATE_CHARACTERISTIC_UUID),
                        BluetoothGattCharacteristic.PROPERTY_READ |
                                BluetoothGattCharacteristic.PROPERTY_NOTIFY,
                        BluetoothGattCharacteristic.PERMISSION_READ);
        stateCharacteristic.setValue(latestStateJson.getBytes(StandardCharsets.UTF_8));
        stateCharacteristic.addDescriptor(
                new BluetoothGattDescriptor(
                        CLIENT_CONFIG_DESCRIPTOR_UUID,
                        BluetoothGattDescriptor.PERMISSION_READ |
                                BluetoothGattDescriptor.PERMISSION_WRITE));

        BluetoothGattCharacteristic mapCharacteristic =
                new BluetoothGattCharacteristic(
                        UUID.fromString(MAP_CHARACTERISTIC_UUID),
                        BluetoothGattCharacteristic.PROPERTY_READ,
                        BluetoothGattCharacteristic.PERMISSION_READ);
        mapCharacteristic.setValue(latestMapJson.getBytes(StandardCharsets.UTF_8));

        service.addCharacteristic(commandCharacteristic);
        service.addCharacteristic(stateCharacteristic);
        service.addCharacteristic(mapCharacteristic);
        gattServer.addService(service);
    }

    @SuppressLint("MissingPermission")
    private static void startAdvertising(Context context) {
        BluetoothManager bluetoothManager =
                (BluetoothManager) context.getSystemService(Context.BLUETOOTH_SERVICE);

        if (bluetoothManager == null) {
            throw new IllegalStateException("BluetoothManager unavailable.");
        }

        BluetoothAdapter adapter = bluetoothManager.getAdapter();
        if (adapter == null || !adapter.isEnabled()) {
            throw new IllegalStateException("Bluetooth adapter unavailable or disabled.");
        }

        if (!adapter.isMultipleAdvertisementSupported()) {
            throw new IllegalStateException("BLE peripheral advertising is not supported on this device.");
        }

        advertiser = adapter.getBluetoothLeAdvertiser();
        if (advertiser == null) {
            throw new IllegalStateException("BLE advertiser unavailable.");
        }

        AdvertiseSettings settings =
                new AdvertiseSettings.Builder()
                        .setAdvertiseMode(AdvertiseSettings.ADVERTISE_MODE_LOW_LATENCY)
                        .setConnectable(true)
                        .setTimeout(0)
                        .setTxPowerLevel(AdvertiseSettings.ADVERTISE_TX_POWER_MEDIUM)
                        .build();

        AdvertiseData data =
                new AdvertiseData.Builder()
                        .setIncludeDeviceName(false)
                        .addServiceUuid(new ParcelUuid(UUID.fromString(SERVICE_UUID)))
                        .build();

        AdvertiseData scanResponse =
                new AdvertiseData.Builder()
                        .setIncludeDeviceName(true)
                        .build();

        adapter.setName("QWR XR");
        advertiser.startAdvertising(settings, data, scanResponse, advertiseCallback);
    }

    private static boolean hasBlePermissions(Context context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            return true;
        }

        return context.checkSelfPermission(Manifest.permission.BLUETOOTH_ADVERTISE)
                == PackageManager.PERMISSION_GRANTED
                && context.checkSelfPermission(Manifest.permission.BLUETOOTH_CONNECT)
                == PackageManager.PERMISSION_GRANTED;
    }

    private static void requestBlePermissions(Context context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || !(context instanceof Activity)) {
            return;
        }

        ((Activity) context).requestPermissions(
                new String[]{
                        Manifest.permission.BLUETOOTH_CONNECT,
                        Manifest.permission.BLUETOOTH_ADVERTISE
                },
                9104);
    }

    private static final AdvertiseCallback advertiseCallback = new AdvertiseCallback() {
        @Override
        public void onStartSuccess(AdvertiseSettings settingsInEffect) {
            setStatus("BLE advertising started.");
        }

        @Override
        public void onStartFailure(int errorCode) {
            setStatus("BLE advertising failed: " + errorCode);
        }
    };

    private static final BluetoothGattServerCallback gattCallback =
            new BluetoothGattServerCallback() {
                @Override
                public void onConnectionStateChange(
                        BluetoothDevice device,
                        int status,
                        int newState) {
                    Log.i(TAG, "Connection state changed: " + newState);
                    if (newState == BluetoothProfile.STATE_CONNECTED) {
                        connectedDevice = device;
                    } else if (connectedDevice != null &&
                            connectedDevice.getAddress().equals(device.getAddress())) {
                        connectedDevice = null;
                        stateNotificationsEnabled = false;
                    }
                }

                @Override
                public void onCharacteristicReadRequest(
                        BluetoothDevice device,
                        int requestId,
                        int offset,
                        BluetoothGattCharacteristic characteristic) {
                    String characteristicUuid = characteristic.getUuid().toString();
                    if (STATE_CHARACTERISTIC_UUID.equals(characteristicUuid)) {
                        sendJsonReadResponse(device, requestId, offset, latestStateJson);
                        return;
                    }

                    if (MAP_CHARACTERISTIC_UUID.equals(characteristicUuid)) {
                        sendJsonReadResponse(device, requestId, offset, latestMapJson);
                        return;
                    }

                    {
                        sendGattResponse(device, requestId, BluetoothGatt.GATT_FAILURE, offset, null);
                        return;
                    }
                }

                @Override
                public void onDescriptorReadRequest(
                        BluetoothDevice device,
                        int requestId,
                        int offset,
                        BluetoothGattDescriptor descriptor) {
                    byte[] value = stateNotificationsEnabled ?
                            BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE :
                            BluetoothGattDescriptor.DISABLE_NOTIFICATION_VALUE;

                    sendGattResponse(
                            device,
                            requestId,
                            BluetoothGatt.GATT_SUCCESS,
                            offset,
                            value);
                }

                @Override
                public void onDescriptorWriteRequest(
                        BluetoothDevice device,
                        int requestId,
                        BluetoothGattDescriptor descriptor,
                        boolean preparedWrite,
                        boolean responseNeeded,
                        int offset,
                        byte[] value) {
                    if (CLIENT_CONFIG_DESCRIPTOR_UUID.equals(descriptor.getUuid())) {
                        descriptor.setValue(value);
                        stateNotificationsEnabled =
                                value != null &&
                                        value.length > 0 &&
                                        (value[0] & 0x01) != 0;
                        connectedDevice = device;
                        setStatus(stateNotificationsEnabled ?
                                "State notifications enabled." :
                                "State notifications disabled.");
                    }

                    if (responseNeeded) {
                        sendGattResponse(
                                device,
                                requestId,
                                BluetoothGatt.GATT_SUCCESS,
                                offset,
                                value);
                    }
                }

                @Override
                public void onCharacteristicWriteRequest(
                        BluetoothDevice device,
                        int requestId,
                        BluetoothGattCharacteristic characteristic,
                        boolean preparedWrite,
                        boolean responseNeeded,
                        int offset,
                        byte[] value) {
                    if (COMMAND_CHARACTERISTIC_UUID.equals(
                            characteristic.getUuid().toString())) {
                        String message = new String(value, StandardCharsets.UTF_8);
                        incomingMessages.add(message);
                        setStatus("Received BLE command: " + message);
                    }

                    if (responseNeeded) {
                        sendGattResponse(
                                device,
                                requestId,
                                BluetoothGatt.GATT_SUCCESS,
                                offset,
                                value);
                    }
                }
            };

    private static void sendGattResponse(
            BluetoothDevice device,
            int requestId,
            int status,
            int offset,
            byte[] value) {
        if (gattServer != null) {
            gattServer.sendResponse(device, requestId, status, offset, value);
        }
    }

    private static void sendJsonReadResponse(
            BluetoothDevice device,
            int requestId,
            int offset,
            String json) {
        byte[] source = json.getBytes(StandardCharsets.UTF_8);
        if (offset > source.length) {
            sendGattResponse(device, requestId, BluetoothGatt.GATT_INVALID_OFFSET, offset, null);
            return;
        }

        byte[] value = new byte[source.length - offset];
        System.arraycopy(source, offset, value, 0, value.length);
        sendGattResponse(device, requestId, BluetoothGatt.GATT_SUCCESS, offset, value);
    }

    private static void setStatus(String status) {
        lastStatus = status;
        Log.i(TAG, status);
    }
}
