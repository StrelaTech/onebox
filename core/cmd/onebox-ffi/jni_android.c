#if defined(__ANDROID__)

#include <jni.h>
#include <stddef.h>
#include "_cgo_export.h"

static const char *jstr(JNIEnv *env, jstring s) {
    if (s == NULL) return NULL;
    return (*env)->GetStringUTFChars(env, s, NULL);
}

static void release_jstr(JNIEnv *env, jstring s, const char *chars) {
    if (s != NULL && chars != NULL) {
        (*env)->ReleaseStringUTFChars(env, s, chars);
    }
}

JNIEXPORT jint JNICALL Java_com_strela_onebox_CoreBridge_nativeStart(
    JNIEnv *env, jobject thiz, jstring dataDir, jstring tunSocket, jstring xrayBin) {
    (void)thiz;
    const char *d = jstr(env, dataDir);
    const char *t = jstr(env, tunSocket);
    const char *x = jstr(env, xrayBin);
    int rc = onebox_start((char *)d, (char *)t, (char *)x);
    release_jstr(env, dataDir, d);
    release_jstr(env, tunSocket, t);
    release_jstr(env, xrayBin, x);
    return (jint)rc;
}

JNIEXPORT void JNICALL Java_com_strela_onebox_CoreBridge_nativeStop(
    JNIEnv *env, jobject thiz) {
    (void)env;
    (void)thiz;
    onebox_stop();
}

JNIEXPORT void JNICALL Java_com_strela_onebox_CoreBridge_nativeAutostart(
    JNIEnv *env, jobject thiz) {
    (void)env;
    (void)thiz;
    onebox_autostart();
}

JNIEXPORT jstring JNICALL Java_com_strela_onebox_CoreBridge_nativeLastError(
    JNIEnv *env, jobject thiz) {
    (void)thiz;
    char *msg = onebox_last_error();
    if (msg == NULL) return NULL;
    jstring result = (*env)->NewStringUTF(env, msg);
    onebox_free(msg);
    return result;
}

#endif
