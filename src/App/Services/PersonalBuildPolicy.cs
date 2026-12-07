namespace IPhoneMirror.App.Services;

// Keep the personal build's input policy at the transport entry points as well
// as in its UI, so saved layouts and old commands cannot start Bluetooth HID.
internal static class PersonalBuildPolicy
{
    internal static bool IsPersonalBuild => true;
    internal static bool BluetoothInputEnabled => !IsPersonalBuild;
    internal const string BluetoothInputDisabledMessage =
        "Bluetooth input is disabled in this personal build. Connect your iPhone by USB and choose USB touch control.";

    internal static bool IsControlModeAllowed(ReverseControlMode mode) =>
        mode is ReverseControlMode.None or ReverseControlMode.Usb or ReverseControlMode.Wireless;

    internal static ReverseControlMode NormalizeControlMode(ReverseControlMode mode) =>
        IsControlModeAllowed(mode) ? mode : ReverseControlMode.Usb;
}
