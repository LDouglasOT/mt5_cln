String money(num v) => v.toStringAsFixed(2);
String signed(num v) => '${v >= 0 ? '+' : ''}${money(v)}';
String stamp(DateTime t) => t.toString().substring(0, 19);
String compact(num v) => v.abs() >= 1e6
    ? '${money(v / 1e6)}M'
    : v.abs() >= 1e3
        ? '${money(v / 1e3)}K'
        : money(v);
