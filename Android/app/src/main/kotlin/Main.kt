package ear.buds.tray

import android.Manifest
import android.app.Application
import android.os.Bundle
import android.system.Os
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.appcompat.app.AppCompatActivity
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.ui.Alignment
import java.util.Locale
import skip.foundation.ProcessInfo
import skip.ui.ColorScheme
import skip.ui.ComposeContext
import skip.ui.PresentationRoot
import skip.ui.UIApplication

class AndroidAppMain : Application() {
    override fun onCreate() {
        super.onCreate()
        Os.setenv("LANG", Locale.getDefault().toLanguageTag(), true)
        ProcessInfo.launch(applicationContext)
    }
}

class MainActivity : AppCompatActivity() {
    private external fun prepareBluetooth()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        System.loadLibrary("EarBudsTray")
        prepareBluetooth()
        requestPermissions(
            arrayOf(
                Manifest.permission.BLUETOOTH_SCAN,
                Manifest.permission.BLUETOOTH_CONNECT,
                Manifest.permission.POST_NOTIFICATIONS,
            ),
            0,
        )
        UIApplication.launch(this)
        enableEdgeToEdge()
        setContent {
            val colorScheme = if (isSystemInDarkTheme()) ColorScheme.dark else ColorScheme.light
            PresentationRoot(defaultColorScheme = colorScheme, context = ComposeContext()) { context
                ->
                Box(
                    modifier = context.modifier.fillMaxSize(),
                    contentAlignment = Alignment.Center,
                ) {
                    EarBudsTrayRootView().Compose(context = context.content())
                }
            }
        }
    }
}
