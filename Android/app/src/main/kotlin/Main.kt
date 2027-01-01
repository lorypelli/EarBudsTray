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
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Alignment
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.dp
import java.util.Locale
import skip.foundation.ProcessInfo
import skip.ui.ColorScheme
import skip.ui.ComposeContext
import skip.ui.PresentationRoot
import skip.ui.UIApplication

private const val UI_SCALE = 0.85f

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
            val density = LocalDensity.current
            val scaled = Density(density.density * UI_SCALE, density.fontScale)
            CompositionLocalProvider(LocalDensity provides scaled) {
                val colorScheme = if (isSystemInDarkTheme()) ColorScheme.dark else ColorScheme.light
                PresentationRoot(defaultColorScheme = colorScheme, context = ComposeContext()) {
                    context ->
                    Box(
                        modifier = context.modifier.fillMaxSize(),
                        contentAlignment = Alignment.Center,
                    ) {
                        EarBudsTrayRootView()
                            .material3Button { options ->
                                options.copy(contentPadding = PaddingValues(12.dp, 8.dp))
                            }
                            .Compose(context = context.content())
                    }
                }
            }
        }
    }
}
