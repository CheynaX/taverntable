package taverntable

import (
	"strings"
	"testing"
)

// Test caller addresses (bech32 "g" addresses derived from the names,
// the same scheme as gno.land/p/nt/testutils TestAddress).
var (
	alice   = address("g1v9kxjcm9ta047h6lta047h6lta047h6lzd40gh")
	bob     = address("g1vfhkyh6lta047h6lta047h6lta047h6l03vdhu")
	charlie = address("g1vd5xzunvd9j47h6lta047h6lta047h6l6a3cm8")
	dave    = address("g1v3shve2lta047h6lta047h6lta047h6lel7d9l")
	erin    = address("g1v4exjmjlta047h6lta047h6lta047h6lv8sj8d")
)

func reset() {
	spots = nil
	items = nil
	verifiedBy = map[string]bool{}
	staleBy = map[string]bool{}
	totalVerifications = 0
	totalStaleReports = 0
}

func TestAddSpotAndItem(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice))
	AddSpot(cross(cur), "Kedai Senja", "Kediri", "coffee", "best tubruk")
	AddItem(cross(cur), 1, "Kopi Tubruk", 8000, "IDR")
	testing.SetRealm(testing.NewUserRealm(bob))
	AddSpot(cross(cur), "Soto Pagi", "Kediri", "breakfast", "")
	AddItem(cross(cur), 2, "Soto Ayam", 12000, "IDR")
	if SpotCount() != 2 || ItemCount() != 2 {
		t.Fatalf("counts: %s", Stats())
	}
	info := SpotInfo(1)
	if !strings.Contains(info, "Kedai Senja") || !strings.Contains(info, "IDR 8,000") {
		t.Fatalf("SpotInfo missing data:\n%s", info)
	}
	if !strings.Contains(ItemInfo(2), "Soto Ayam") {
		t.Fatalf("ItemInfo missing data:\n%s", ItemInfo(2))
	}
}

func TestDuplicateSpotRejected(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice))
	AddSpot(cross(cur), "Kedai Senja", "Kediri", "coffee", "")
	testing.SetRealm(testing.NewUserRealm(bob))
	if revive(func() {
		AddSpot(cross(cur), "kedai senja", "KEDIRI", "cafe", "")
	}) == nil {
		t.Fatalf("expected abort: spot already exists in this area")
	}
	// Same name in a different area is a different spot.
	AddSpot(cross(cur), "Kedai Senja", "Blitar", "coffee", "")
	if SpotCount() != 2 {
		t.Fatalf("expected 2 spots, got %d", SpotCount())
	}
}

func TestDuplicateItemRejected(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice))
	AddSpot(cross(cur), "Kedai Senja", "Kediri", "coffee", "best tubruk")
	AddItem(cross(cur), 1, "Kopi Tubruk", 8000, "IDR")
	testing.SetRealm(testing.NewUserRealm(bob))
	AddSpot(cross(cur), "Soto Pagi", "Kediri", "breakfast", "")
	AddItem(cross(cur), 2, "Soto Ayam", 12000, "IDR")
	testing.SetRealm(testing.NewUserRealm(charlie))
	if revive(func() {
		AddItem(cross(cur), 1, "kopi tubruk", 9000, "IDR")
	}) == nil {
		t.Fatalf("expected abort: item already on this spot's menu")
	}
}

func TestValidation(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice))
	if revive(func() {
		AddSpot(cross(cur), "x", "Kediri", "coffee", "")
	}) == nil {
		t.Fatalf("expected abort: name too short")
	}
	if revive(func() {
		AddSpot(cross(cur), "Kedai", "Kediri", "coffee", strings.Repeat("a", 161))
	}) == nil {
		t.Fatalf("expected abort: note too long")
	}
	AddSpot(cross(cur), "Kedai", "Kediri", "coffee", "")
	if revive(func() {
		AddItem(cross(cur), 1, "Kopi", 0, "IDR")
	}) == nil {
		t.Fatalf("expected abort: price must be positive")
	}
	if revive(func() {
		AddItem(cross(cur), 1, "Kopi", -5, "IDR")
	}) == nil {
		t.Fatalf("expected abort: price must be positive")
	}
	if revive(func() {
		AddItem(cross(cur), 1, "Kopi", 8000, "RUPIAH")
	}) == nil {
		t.Fatalf("expected abort: currency must be a 3-letter code")
	}
	if revive(func() {
		AddItem(cross(cur), 1, "Kopi", 8000, "ID1")
	}) == nil {
		t.Fatalf("expected abort: currency must be a 3-letter code")
	}
	// Lowercase currency is normalized.
	AddItem(cross(cur), 1, "Kopi", 8000, "idr")
	if items[0].Currency != "IDR" {
		t.Fatalf("currency not normalized: %s", items[0].Currency)
	}
}

func TestInvalidIDs(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice))
	AddSpot(cross(cur), "Kedai Senja", "Kediri", "coffee", "best tubruk")
	AddItem(cross(cur), 1, "Kopi Tubruk", 8000, "IDR")
	testing.SetRealm(testing.NewUserRealm(bob))
	AddSpot(cross(cur), "Soto Pagi", "Kediri", "breakfast", "")
	AddItem(cross(cur), 2, "Soto Ayam", 12000, "IDR")
	testing.SetRealm(testing.NewUserRealm(charlie))
	if revive(func() {
		AddItem(cross(cur), 99, "Kopi", 8000, "IDR")
	}) == nil {
		t.Fatalf("expected abort: spot not found")
	}
	if revive(func() {
		VerifyPrice(cross(cur), 99)
	}) == nil {
		t.Fatalf("expected abort: item not found")
	}
	if revive(func() {
		ReportStale(cross(cur), 0)
	}) == nil {
		t.Fatalf("expected abort: item not found")
	}
	if revive(func() {
		UpdatePrice(cross(cur), 42, 9000)
	}) == nil {
		t.Fatalf("expected abort: item not found")
	}
}

func TestRanking(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice))
	AddSpot(cross(cur), "Kedai Senja", "Kediri", "coffee", "best tubruk")
	AddItem(cross(cur), 1, "Kopi Tubruk", 8000, "IDR")
	testing.SetRealm(testing.NewUserRealm(bob))
	AddSpot(cross(cur), "Soto Pagi", "Kediri", "breakfast", "")
	AddItem(cross(cur), 2, "Soto Ayam", 12000, "IDR")
	// Item 2 (Soto) gets verified twice, item 1 reported stale once:
	// spot 2 must outrank spot 1.
	testing.SetRealm(testing.NewUserRealm(alice))
	VerifyPrice(cross(cur), 2)
	testing.SetRealm(testing.NewUserRealm(charlie))
	VerifyPrice(cross(cur), 2)
	ReportStale(cross(cur), 1)
	top := TopSpots(10)
	soto := strings.Index(top, "Soto Pagi")
	kedai := strings.Index(top, "Kedai Senja")
	if soto < 0 || kedai < 0 || soto > kedai {
		t.Fatalf("ranking wrong:\n%s", top)
	}
	ranked := rankedSpots()
	if ranked[0].ID != 2 || ranked[1].ID != 1 {
		t.Fatalf("ranked IDs = %d, %d; want 2, 1", ranked[0].ID, ranked[1].ID)
	}
}

func TestFreshnessDecaysWithAge(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice))
	AddSpot(cross(cur), "Kedai Senja", "Kediri", "coffee", "best tubruk")
	AddItem(cross(cur), 1, "Kopi Tubruk", 8000, "IDR")
	testing.SetRealm(testing.NewUserRealm(bob))
	AddSpot(cross(cur), "Soto Pagi", "Kediri", "breakfast", "")
	AddItem(cross(cur), 2, "Soto Ayam", 12000, "IDR")
	if got := Freshness(1); got != 10 {
		t.Fatalf("fresh price score = %d, want 10 (recency only)", got)
	}
	testing.SetHeight(1000 + 60000)
	if got := Freshness(1); got != 2 {
		t.Fatalf("aged price score = %d, want 2", got)
	}
	testing.SetHeight(1000 + 500000)
	if got := Freshness(1); got != 0 {
		t.Fatalf("ancient price score = %d, want 0", got)
	}
}

func TestRenderHomeAndSpot(cur realm, t *testing.T) {
	reset()
	home := Render("")
	if !strings.Contains(home, "TavernTable") || !strings.Contains(home, "empty") {
		t.Fatalf("empty home render:\n%s", home)
	}
	testing.SetRealm(testing.NewUserRealm(alice))
	AddSpot(cross(cur), "Kedai Senja", "Kediri", "coffee", "best tubruk")
	AddItem(cross(cur), 1, "Kopi Tubruk", 8000, "IDR")
	testing.SetRealm(testing.NewUserRealm(bob))
	AddSpot(cross(cur), "Soto Pagi", "Kediri", "breakfast", "")
	AddItem(cross(cur), 2, "Soto Ayam", 12000, "IDR")
	testing.SetRealm(testing.NewUserRealm(charlie))
	VerifyPrice(cross(cur), 1)
	home = Render("")
	for _, want := range []string{"Kedai Senja", "Soto Pagi", "2 spots", "How it works"} {
		if !strings.Contains(home, want) {
			t.Fatalf("home render missing %q:\n%s", want, home)
		}
	}
	spot := Render("spot/1")
	for _, want := range []string{"Kedai Senja", "Kopi Tubruk", "IDR 8,000"} {
		if !strings.Contains(spot, want) {
			t.Fatalf("spot render missing %q:\n%s", want, spot)
		}
	}
	if !strings.Contains(Render("spot/99"), "No such spot") {
		t.Fatalf("missing spot render wrong")
	}
	if !strings.Contains(Render("nonsense"), "Unknown page") {
		t.Fatalf("unknown path render wrong")
	}
}

func TestRenderEscapesMarkdown(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(erin))
	AddSpot(cross(cur), "[click](https://evil.example)", "Kediri", "coffee", "")
	home := Render("")
	if strings.Contains(home, "[click](https://evil.example)") {
		t.Fatalf("markdown injection not escaped:\n%s", home)
	}
}

func TestFormatPrice(t *testing.T) {
	cases := []struct {
		price int64
		want  string
	}{
		{500, "IDR 500"},
		{8000, "IDR 8,000"},
		{150000, "IDR 150,000"},
		{1234567, "IDR 1,234,567"},
	}
	for _, c := range cases {
		if got := formatPrice(c.price, "IDR"); got != c.want {
			t.Fatalf("formatPrice(%d) = %q, want %q", c.price, got, c.want)
		}
	}
}
