package io.flutter.plugins.videoplayer;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import android.net.Uri;
import androidx.media3.datasource.DataSource;
import androidx.media3.datasource.DataSpec;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.annotation.Config;

@RunWith(RobolectricTestRunner.class)
@Config(sdk = 34)
public class HttpsDataSourceTest {
  @Test public void rejectsInsecureChildManifestRequestBeforeIO() throws Exception {
    DataSource delegate = mock(DataSource.class);
    HttpsDataSource source = new HttpsDataSource(delegate);
    assertThrows(java.io.IOException.class, () -> source.open(new DataSpec(Uri.parse("http://example.test/key"))));
    assertThrows(java.io.IOException.class, () -> source.open(new DataSpec(Uri.parse("file:///private/file"))));
    assertThrows(java.io.IOException.class, () -> source.open(new DataSpec(Uri.parse("https://user:secret@example.test/video"))));
    verifyNoInteractions(delegate);
  }
  @Test public void delegatesSecureRequests() throws Exception {
    DataSource delegate = mock(DataSource.class);
    when(delegate.open(any())).thenReturn(123L);
    HttpsDataSource source = new HttpsDataSource(delegate);
    assertEquals(123L, source.open(new DataSpec(Uri.parse("https://example.test/video"))));
    source.close(); verify(delegate).close();
  }
}
