package taverntable

import "testing"

func TestVerifyPriceRules(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice))
	AddSpot(cross(cur), "Kedai Senja", "Kediri", "coffee", "best tubruk")
	AddItem(cross(cur), 1, "Kopi Tubruk", 8000, "IDR")
	testing.SetRealm(testing.NewUserRealm(bob))
	AddSpot(cross(cur), "Soto Pagi", "Kediri", "breakfast", "")
	AddItem(cross(cur), 2, "Soto Ayam", 12000, "IDR")
	// Creator cannot verify own item.
	testing.SetRealm(testing.NewUserRealm(alice))
	if revive(func() {
		VerifyPrice(cross(cur), 1)
	}) == nil {
		t.Fatalf("expected abort: you cannot verify your own item")
	}
	// Others can, once each.
	testing.SetRealm(testing.NewUserRealm(bob))
	VerifyPrice(cross(cur), 1)
	if revive(func() {
		VerifyPrice(cross(cur), 1)
	}) == nil {
		t.Fatalf("expected abort: already verified this price version")
	}
	testing.SetRealm(testing.NewUserRealm(charlie))
	VerifyPrice(cross(cur), 1)
	if items[0].Verifications != 2 {
		t.Fatalf("expected 2 verifications, got %d", items[0].Verifications)
	}
	// Freshness: 2*10 + recency 10 = 30 at the same height.
	if got := Freshness(1); got != 30 {
		t.Fatalf("freshness = %d, want 30", got)
	}
}

func TestReportStaleRules(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice))
	AddSpot(cross(cur), "Kedai Senja", "Kediri", "coffee", "best tubruk")
	AddItem(cross(cur), 1, "Kopi Tubruk", 8000, "IDR")
	testing.SetRealm(testing.NewUserRealm(bob))
	AddSpot(cross(cur), "Soto Pagi", "Kediri", "breakfast", "")
	AddItem(cross(cur), 2, "Soto Ayam", 12000, "IDR")
	testing.SetRealm(testing.NewUserRealm(alice))
	if revive(func() {
		ReportStale(cross(cur), 1)
	}) == nil {
		t.Fatalf("expected abort: you cannot report your own item stale")
	}
	testing.SetRealm(testing.NewUserRealm(bob))
	ReportStale(cross(cur), 1)
	if revive(func() {
		ReportStale(cross(cur), 1)
	}) == nil {
		t.Fatalf("expected abort: already reported this price version stale")
	}
	if revive(func() {
		VerifyPrice(cross(cur), 1)
	}) == nil {
		t.Fatalf("expected abort: you reported this price stale; wait for an update")
	}
	// Freshness: -15 + recency 10 = -5.
	if got := Freshness(1); got != -5 {
		t.Fatalf("freshness = %d, want -5", got)
	}
}

func TestVerifyThenStaleRejected(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice))
	AddSpot(cross(cur), "Kedai Senja", "Kediri", "coffee", "best tubruk")
	AddItem(cross(cur), 1, "Kopi Tubruk", 8000, "IDR")
	testing.SetRealm(testing.NewUserRealm(bob))
	AddSpot(cross(cur), "Soto Pagi", "Kediri", "breakfast", "")
	AddItem(cross(cur), 2, "Soto Ayam", 12000, "IDR")
	testing.SetRealm(testing.NewUserRealm(charlie))
	VerifyPrice(cross(cur), 1)
	if revive(func() {
		ReportStale(cross(cur), 1)
	}) == nil {
		t.Fatalf("expected abort: you verified this price; you cannot also report it stale")
	}
}

func TestUpdatePriceResetsVotes(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice))
	AddSpot(cross(cur), "Kedai Senja", "Kediri", "coffee", "best tubruk")
	AddItem(cross(cur), 1, "Kopi Tubruk", 8000, "IDR")
	testing.SetRealm(testing.NewUserRealm(bob))
	AddSpot(cross(cur), "Soto Pagi", "Kediri", "breakfast", "")
	AddItem(cross(cur), 2, "Soto Ayam", 12000, "IDR")
	testing.SetRealm(testing.NewUserRealm(bob))
	VerifyPrice(cross(cur), 1)
	testing.SetRealm(testing.NewUserRealm(charlie))
	ReportStale(cross(cur), 1)
	// A stranger cannot update the price.
	testing.SetRealm(testing.NewUserRealm(dave))
	if revive(func() {
		UpdatePrice(cross(cur), 1, 9000)
	}) == nil {
		t.Fatalf("expected abort: only the item creator or spot creator can update the price")
	}
	// Same price is rejected.
	testing.SetRealm(testing.NewUserRealm(alice))
	if revive(func() {
		UpdatePrice(cross(cur), 1, 8000)
	}) == nil {
		t.Fatalf("expected abort: new price is the same as the current price")
	}
	// Creator updates: version bumps, votes reset.
	UpdatePrice(cross(cur), 1, 9000)
	item := items[0]
	if item.Price != 9000 || item.Version != 2 || item.PriceChanges != 1 {
		t.Fatalf("after update: price=%d version=%d changes=%d",
			item.Price, item.Version, item.PriceChanges)
	}
	if item.Verifications != 0 || item.StaleReports != 0 {
		t.Fatalf("votes not reset: ✓%d ⚠%d", item.Verifications, item.StaleReports)
	}
	if item.TotalVerified != 1 || item.TotalStale != 1 {
		t.Fatalf("lifetime totals lost: ✓%d ⚠%d", item.TotalVerified, item.TotalStale)
	}
	// Previous voters may vote again on the new version.
	testing.SetRealm(testing.NewUserRealm(bob))
	VerifyPrice(cross(cur), 1)
	testing.SetRealm(testing.NewUserRealm(charlie))
	VerifyPrice(cross(cur), 1)
	if items[0].Verifications != 2 {
		t.Fatalf("expected 2 verifications on v2, got %d", items[0].Verifications)
	}
}

func TestSpotCreatorCanUpdateOthersItem(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice))
	AddSpot(cross(cur), "Kedai Senja", "Kediri", "coffee", "")
	testing.SetRealm(testing.NewUserRealm(bob))
	AddItem(cross(cur), 1, "Kopi Tubruk", 8000, "IDR")
	// Alice owns the spot, so she can correct Bob's item price.
	testing.SetRealm(testing.NewUserRealm(alice))
	UpdatePrice(cross(cur), 1, 8500)
	if items[0].Price != 8500 {
		t.Fatalf("price = %d, want 8500", items[0].Price)
	}
}
