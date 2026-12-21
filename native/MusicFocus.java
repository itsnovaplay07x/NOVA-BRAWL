package games.novabrawl.lobby;

import android.content.Context;
import android.media.AudioAttributes;
import android.media.AudioFocusRequest;
import android.media.AudioManager;
import android.os.Build;

// Keep the application service only, never an Activity reference.
public final class MusicFocus implements AudioManager.OnAudioFocusChangeListener {
    private static volatile MusicFocus current;
    private final AudioManager manager;
    private AudioFocusRequest request;
    private volatile boolean audible;

    private MusicFocus(Context context) {
        manager=(AudioManager)context.getApplicationContext().getSystemService(Context.AUDIO_SERVICE);
    }

    public static boolean acquire(Context context) {
        if (current!=null) return granted();
        MusicFocus focus=new MusicFocus(context);
        current=focus;
        int result;
        if (Build.VERSION.SDK_INT>=26) {
            AudioAttributes attrs=new AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_GAME)
                .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build();
            focus.request=new AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
                .setAudioAttributes(attrs).setWillPauseWhenDucked(true)
                .setAcceptsDelayedFocusGain(true).setOnAudioFocusChangeListener(focus).build();
            result=focus.manager.requestAudioFocus(focus.request);
        } else {
            result=focus.manager.requestAudioFocus(focus,AudioManager.STREAM_MUSIC,AudioManager.AUDIOFOCUS_GAIN);
        }
        focus.audible=result==AudioManager.AUDIOFOCUS_REQUEST_GRANTED;
        return focus.audible;
    }

    public void onAudioFocusChange(int change) {
        audible=change==AudioManager.AUDIOFOCUS_GAIN;
    }

    public static boolean granted() {
        MusicFocus focus=current;
        return focus!=null && focus.audible;
    }

    public static void release() {
        MusicFocus focus=current;
        current=null;
        if (focus==null) return;
        if (Build.VERSION.SDK_INT>=26) focus.manager.abandonAudioFocusRequest(focus.request);
        else focus.manager.abandonAudioFocus(focus);
    }
}
