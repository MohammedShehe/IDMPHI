# Creates the missing android/ platform folder and adds the permissions the app needs.
flutter create --platforms=android --org com.idmphi .
$manifest = "android/app/src/main/AndroidManifest.xml"
$xml = Get-Content $manifest -Raw
if ($xml -notmatch "RECORD_AUDIO") {
  $perms = @"
    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.CAMERA"/>
    <uses-permission android:name="android.permission.RECORD_AUDIO"/>
    <uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS"/>
    <uses-permission android:name="android.permission.BLUETOOTH"/>
    <uses-permission android:name="android.permission.BLUETOOTH_CONNECT"/>
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>
    <uses-feature android:name="android.hardware.camera" android:required="false"/>
    <queries>
        <intent><action android:name="android.speech.RecognitionService"/></intent>
    </queries>
"@
  $xml = $xml -replace "<application", ($perms + "`n    <application")
  Set-Content $manifest $xml
}
Write-Host "Done. Jitsi and hand tracking need minSdk 26+: if the build complains, set minSdk = 26 in android/app/build.gradle(.kts)."
