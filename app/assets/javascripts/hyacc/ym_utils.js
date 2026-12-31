hyacc.ym = hyacc.ym || {};

hyacc.ym.normalizeYm = function(value) {
  let ym = toInt(value);
  if (ym >= 1 && ym <= 12) {
    const now = new Date();
    const year = now.getFullYear();
    const month = now.getMonth() + 1;

    // 現在年月の1ヶ月先までを上限とする
    let maxYear = year;
    let maxMonth = month + 1;
    if (maxMonth > 12) {
      maxMonth = 1;
      maxYear += 1;
    }
    const maxYm = maxYear * 100 + maxMonth;

    // 前年・当年・翌年のうち、上限以下で最も新しい年月を採用する
    const candidates = [
      (year - 1) * 100 + ym,
      year * 100 + ym,
      (year + 1) * 100 + ym
    ];

    let chosen = candidates[0];
    for (const candidate of candidates) {
      if (candidate <= maxYm) {
        chosen = candidate;
      }
    }
    return chosen.toString();
  }
  return null;
};
