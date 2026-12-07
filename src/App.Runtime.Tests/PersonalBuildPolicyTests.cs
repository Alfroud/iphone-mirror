using System.Text.Json;
using System.Windows;
using System.Windows.Threading;
using IPhoneMirror.App.Services;
using IPhoneMirror.App.ViewModels;

namespace IPhoneMirror.App.Runtime.Tests;

internal static partial class Program
{
    // No device, Bluetooth advertising, bridge process, or input is needed.
    private static int RunPersonalBuildPolicyTests()
    {
        SynchronizationContext.SetSynchronizationContext(
            new DispatcherSynchronizationContext(Dispatcher.CurrentDispatcher));
        var app = new App { IsUiPreviewMode = true, ShutdownMode = ShutdownMode.OnExplicitShutdown };
        app.InitializeComponent();
        var vm = new MainViewModel();
        try
        {
            InteractionAssert(vm.MirroringAutoControlModes.All(option =>
                    option.Mode != ReverseControlMode.Bluetooth),
                "Bluetooth returned as an automatic input choice.");
            InteractionAssert(PersonalBuildPolicy.NormalizeControlMode(ReverseControlMode.Bluetooth) == ReverseControlMode.Usb &&
                    PersonalBuildPolicy.NormalizeControlMode((ReverseControlMode)999) == ReverseControlMode.Usb,
                "A legacy or invalid input choice did not migrate to USB.");

            var saved = JsonSerializer.Deserialize<PreviewToolbarSettings>(
                """{"Items":["BluetoothControlButton","QuickScreenshotButton"],"IconsOnly":true}""")!;
            InteractionAssert(saved.Items.SequenceEqual(["QuickScreenshotButton"]) && saved.IconsOnly,
                "A saved toolbar retained Bluetooth or lost a permitted custom choice.");
            var bluetoothOnly = new PreviewToolbarSettings { Items = ["BluetoothControlButton"] }.Normalize();
            InteractionAssert(bluetoothOnly.Items.Contains("UsbControlButton") &&
                    !bluetoothOnly.Items.Contains("BluetoothControlButton") &&
                    !PreviewToolbarSettings.AvailableItems.Contains("BluetoothControlButton"),
                "A legacy Bluetooth-only toolbar did not migrate to usable input actions.");

            AwaitMapping(vm.StartBluetoothControlAsync("policy-test-phone"));
            AssertRefused();
            AwaitMapping(vm.EnableBluetoothControlAsync("policy-test-phone",
                fromReverseControl: true, configurationOnly: true));
            AssertRefused();
            InteractionAssert(!vm.CanStartBluetoothControl && !vm.CanToggleBluetoothControl,
                "A disabled Bluetooth command remained executable.");
            Console.WriteLine("PASS personal input policy: saved toolbar migration, USB fallback, direct and setup Bluetooth rejection, no advertising or input.");
            return 0;

            void AssertRefused() => InteractionAssert(
                vm.ControlStatus.Current is { Stage: ControlStage.Failed } status &&
                status.Error == PersonalBuildPolicy.BluetoothInputDisabledMessage &&
                !vm.IsBluetoothControlEnabled && !vm.IsBluetoothPeripheralAdvertising &&
                !vm.BluetoothControlIsInputEnabled,
                "Bluetooth entry point did not explain the refusal before enabling a transport.");
        }
        finally
        {
            WaitReviewTask(vm.ShutdownAsync());
            app.Shutdown();
        }
    }
}
