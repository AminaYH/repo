"use strict";

var durationRE = /(-?(?:\d+\.?\d*|\d*\.?\d+)(?:e[-+]?\d+)?)\s*([\p{L}]*)/giu;

const parse = {};

/**
 * conversion ratios
"] */
parse["seconde"] = parse["second"] = parse["sec"] = parse["s"] = 1;

parse["minute"] = parse["min"] = parse["m"] = parse["s"] * 60;

parse["heure"] = parse["hour"] = parse["hr"] = parse["h"] = parse["m"] * 60;

parse["jour"] =
  parse["jr"] =
  parse["j"] =
  parse["day"] =
  parse["d"] =
    parse["h"] * 24;

parse["semaine"] =
  parse["sem"] =
  parse["week"] =
  parse["wk"] =
  parse["w"] =
    parse["d"] * 7;

parse["mois"] = parse["month"] = parse["b"] = parse["d"] * (365 / 12);

parse["année"] =
  parse["an"] =
  parse["year"] =
  parse["yr"] =
  parse["y"] =
    parse["d"] * 365;

/**
 * convert `str` to ms
 *
 * @param {String} str
 * @param {String} format
 * @return {Number}
 */

export function parseInterval(str = "", format = "s") {
  var result = null;
  // ignore commas/placeholders
  str = (str + "").replace(/(\d)[,_](\d)/g, "$1$2");
  var isNegative = str[0] === "-";
  str.replace(durationRE, function (_, n, units) {
    units = unitRatio(units);
    if (units) result = (result || 0) + Math.abs(parseFloat(n, 10)) * units;
  });

  return result && (result / (unitRatio(format) || 1)) * (isNegative ? -1 : 1);
}

export function unitRatio(str) {
  return parse[str] || parse[str.toLowerCase().replace(/s$/, "")];
}
