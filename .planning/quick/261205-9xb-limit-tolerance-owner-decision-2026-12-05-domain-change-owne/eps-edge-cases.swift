import Foundation
// Mirrors ConsumptionEvent.alcoholGrams: volumeMl * Double(quantity) * abv * density, summed with reduce.
struct E { let ml: Double; let q: Int; let abv: Double }
func grams(_ es: [E], _ d: Double) -> Double { es.reduce(0) { $0 + $1.ml * Double($1.q) * $1.abv * d } }
enum R: String { case safe, caution, exceeded }
func risk(_ p: Double, _ eps: Double) -> R { p < 0.5 ? .safe : (p <= 1.0 + eps ? .caution : .exceeded) }
let oz = 29.5735295625
struct C { let name: String; let es: [E]; let d: Double; let limit: Double; let expect: R }
func rep(_ e: E, _ n: Int) -> [E] { Array(repeating: e, count: n) }
let beerUS = E(ml: 355, q: 1, abv: 0.05), beerCA = E(ml: 341, q: 1, abv: 0.05)
let cases: [C] = [
 C(name: "US F daily: 1 beer 355ml 5%", es: [beerUS], d: 0.789, limit: 14, expect: .caution),
 C(name: "US F daily: 12 fl oz beer (354.88ml)", es: [E(ml: 12*oz, q: 1, abv: 0.05)], d: 0.789, limit: 14, expect: .caution),
 C(name: "US F daily: wine 5 fl oz 12%", es: [E(ml: 5*oz, q: 1, abv: 0.12)], d: 0.789, limit: 14, expect: .caution),
 C(name: "US F daily: spirit 1.5 fl oz 40%", es: [E(ml: 1.5*oz, q: 1, abv: 0.40)], d: 0.789, limit: 14, expect: .caution),
 C(name: "US M daily: 2 beers (2 events)", es: rep(beerUS, 2), d: 0.789, limit: 28, expect: .caution),
 C(name: "US M daily: 2 beers (quantity 2)", es: [E(ml: 355, q: 2, abv: 0.05)], d: 0.789, limit: 28, expect: .caution),
 C(name: "US F weekly: 7 beers", es: rep(beerUS, 7), d: 0.789, limit: 98, expect: .caution),
 C(name: "US M weekly: 14 beers", es: rep(beerUS, 14), d: 0.789, limit: 196, expect: .caution),
 C(name: "US M weekly: 14 mixed (beer/wine/spirit)", es: rep(beerUS,5)+rep(E(ml:5*oz,q:1,abv:0.12),5)+rep(E(ml:1.5*oz,q:1,abv:0.4),4), d: 0.789, limit: 196, expect: .caution),
 C(name: "CA F daily: 2 beers 341ml 5%", es: rep(beerCA, 2), d: 0.789, limit: 2*13.45, expect: .caution),
 C(name: "CA M daily: 3 beers", es: rep(beerCA, 3), d: 0.789, limit: 3*13.45, expect: .caution),
 C(name: "CA F weekly: 10 beers", es: rep(beerCA, 10), d: 0.789, limit: 10*13.45, expect: .caution),
 C(name: "CA M weekly: 15 beers", es: rep(beerCA, 15), d: 0.789, limit: 15*13.45, expect: .caution),
 C(name: "CA F daily: 2 wines 142ml 12%", es: rep(E(ml:142,q:1,abv:0.12), 2), d: 0.789, limit: 2*13.45, expect: .caution),
 C(name: "CA F daily: 2 spirits 43ml 40% (official CA std)", es: rep(E(ml:43,q:1,abv:0.40), 2), d: 0.789, limit: 2*13.45, expect: .caution),
 C(name: "WHO M daily std: 1 beer 500ml 5%", es: [E(ml:500,q:1,abv:0.05)], d: 0.8, limit: 20, expect: .caution),
 C(name: "WHO F daily std: 2 x 125ml 5%", es: rep(E(ml:125,q:1,abv:0.05),2), d: 0.8, limit: 10, expect: .caution),
 C(name: "WHO M weekly std: 5 beers 500ml", es: rep(E(ml:500,q:1,abv:0.05),5), d: 0.8, limit: 100, expect: .caution),
 C(name: "WHO M weekly std: 10 x 250ml + float mix 0.1", es: rep(E(ml:250,q:1,abv:0.05),10), d: 0.8, limit: 100, expect: .caution),
 C(name: "WHO M weekly grams: 5 beers 500ml (98.6%)", es: rep(E(ml:500,q:1,abv:0.05),5), d: 0.789, limit: 100, expect: .caution),
 C(name: "DE M daily std: 600ml 4% x... 2 x 300ml 5%", es: rep(E(ml:300,q:1,abv:0.05),2), d: 0.8, limit: 24, expect: .caution),
 C(name: "AU daily std: 4 x 250ml 5%", es: rep(E(ml:250,q:1,abv:0.05),4), d: 0.8, limit: 40, expect: .caution),
 C(name: "UK weekly std: 14 x 25ml 40% (14 units)", es: rep(E(ml:25,q:1,abv:0.40),14), d: 0.8, limit: 112, expect: .caution),
 C(name: "UK weekly std: 7 x 175ml 8% wine-ish", es: rep(E(ml:175,q:1,abv:0.08),8), d: 0.8, limit: 112, expect: .caution),
 C(name: "UK weekly std: 28 x 125ml 4% (0.1-ish sums)", es: rep(E(ml:125,q:1,abv:0.04),28), d: 0.8, limit: 112, expect: .caution),
 // Truly over by the smallest realistic step: must stay exceeded.
 C(name: "OVER US F: 356ml 5% (+1 ml)", es: [E(ml:356,q:1,abv:0.05)], d: 0.789, limit: 14, expect: .exceeded),
 C(name: "OVER US F: 355ml 5.1%", es: [E(ml:355,q:1,abv:0.051)], d: 0.789, limit: 14, expect: .exceeded),
 C(name: "OVER WHO F std: 251ml 5% (+1 ml)", es: [E(ml:251,q:1,abv:0.05)], d: 0.8, limit: 10, expect: .exceeded),
 C(name: "OVER WHO M weekly std: 5 beers + 1ml", es: rep(E(ml:500,q:1,abv:0.05),4)+[E(ml:501,q:1,abv:0.05)], d: 0.8, limit: 100, expect: .exceeded),
 C(name: "OVER US M weekly: 14 beers + 1 ml", es: rep(beerUS,13)+[E(ml:356,q:1,abv:0.05)], d: 0.789, limit: 196, expect: .exceeded),
 C(name: "OVER CA M weekly: 15 beers + 1 ml", es: rep(beerCA,14)+[E(ml:342,q:1,abv:0.05)], d: 0.789, limit: 15*13.45, expect: .exceeded),
 C(name: "OVER UK weekly: 14 units + 1ml of 40%", es: rep(E(ml:25,q:1,abv:0.40),13)+[E(ml:26,q:1,abv:0.40)], d: 0.8, limit: 112, expect: .exceeded),
 // Safe/caution boundary unchanged (no eps there).
 C(name: "HALF US M daily: 1 beer (50.03%)", es: [beerUS], d: 0.789, limit: 28, expect: .caution),
 C(name: "HALF WHO M std: 250ml 5% (exactly 50%)", es: [E(ml:250,q:1,abv:0.05)], d: 0.8, limit: 20, expect: .caution),
]
print(String(format: "%-50@ %12@ %9@ %9@ %9@ %@", "case" as NSString, "pct" as NSString, "eps=0" as NSString, "0.0005" as NSString, "0.001" as NSString, "expect" as NSString))
var fails = [Double: Int]()
for c in cases {
  let p = grams(c.es, c.d) / c.limit
  var cols = ""
  for eps in [0.0, 0.0005, 0.001] { let r = risk(p, eps); cols += String(format: " %9@", (r == c.expect ? r.rawValue : "✗"+r.rawValue) as NSString); if r != c.expect { fails[eps, default: 0] += 1 } }
  print(String(format: "%-50@ %11.6f%%", c.name as NSString, p*100) + cols + "  " + c.expect.rawValue)
}
print("fails:", fails.sorted { $0.key < $1.key }.map { "eps=\($0.key): \($0.value)" }, "of", cases.count)
