package io.flutter.plugins.videoplayer;

import android.net.Uri;
import androidx.annotation.Nullable;
import androidx.annotation.OptIn;
import androidx.media3.common.util.UnstableApi;
import androidx.media3.datasource.DataSource;
import androidx.media3.datasource.DataSpec;
import androidx.media3.datasource.TransferListener;
import java.io.IOException;
import java.util.List;
import java.util.Map;

/** Enforces HTTPS for every manifest, segment, key and subtitle request. */
@OptIn(markerClass = UnstableApi.class)
final class HttpsDataSource implements DataSource {
  private final DataSource delegate;
  HttpsDataSource(DataSource delegate) { this.delegate = delegate; }
  @Override public void addTransferListener(TransferListener listener) { delegate.addTransferListener(listener); }
  @Override public long open(DataSpec spec) throws IOException {
    if (!"https".equals(spec.uri.getScheme()) || spec.uri.getUserInfo() != null) throw new IOException("HTTPS_REQUIRED");
    return delegate.open(spec);
  }
  @Override public int read(byte[] buffer, int offset, int length) throws IOException { return delegate.read(buffer,offset,length); }
  @Nullable @Override public Uri getUri() { return delegate.getUri(); }
  @Override public Map<String,List<String>> getResponseHeaders() { return delegate.getResponseHeaders(); }
  @Override public void close() throws IOException { delegate.close(); }
}
