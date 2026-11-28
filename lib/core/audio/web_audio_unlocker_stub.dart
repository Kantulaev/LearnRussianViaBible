/// No-op on non-Web platforms; iOS/Android use native audio session config.
void installWebAudioUnlocker() {}

void unlockWebAudioSync() {}

bool get isWebSpeechSupported => false;

bool get hasWebRussianVoice => true;
