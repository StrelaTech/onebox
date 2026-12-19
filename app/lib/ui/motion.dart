/// Global animation switch driven by the `animations` setting.
class Motion {
  Motion._();

  static bool enabled = true;

  static Duration of(Duration duration) =>
      enabled ? duration : Duration.zero;
}
