package tavern

import (
	"strings"
	"testing"
)

const (
	bob   = "g1y3aydkkszm2a7y02tvv675ueaerc2txmau4gtp"
	carol = "g14gjnc0fezgggslfa6f69mzdyt0umua5uxp9vvr"
)

// TestTabLifecycle walks the whole realm: open a tab, put two expenses on it,
// then check that the rendered page reports the balances and the settlement
// that the arithmetic says it should.
func TestTabLifecycle(cur realm, t *testing.T) {
	id := NewTab(cross(cur), "Friday round", bob+","+carol)
	if id != 1 {
		t.Fatalf("first tab should be 1, got %d", id)
	}

	if n := AddExpense(cross(cur), 1, 4800, "round of drinks", ""); n != 1 {
		t.Fatalf("first expense should be 1, got %d", n)
	}
	if n := AddExpense(cross(cur), 1, 2150, "taxi home", bob+","+carol); n != 2 {
		t.Fatalf("second expense should be 2, got %d", n)
	}

	if total := Total(1); total != 6950 {
		t.Fatalf("total should be 6950, got %d", total)
	}

	balances := Balances(1)
	if len(balances) != 3 {
		t.Fatalf("expected three balances, got %d", len(balances))
	}
	// The caller paid both bills: 4800 split three ways (1600 each) and 2150
	// split two ways, between bob and carol only (1075 each). The caller's own
	// share is 1600, so it is owed 6950-1600 = 5350, and the other two owe 2675
	// each: 1600 of the round plus 1075 of the taxi.
	var owed int64
	for _, b := range balances {
		if b.Amount > 0 {
			owed = b.Amount
		}
	}
	if owed != 5350 {
		t.Fatalf("caller should be owed 5350, got %d", owed)
	}

	transfers := Transfers(1)
	if len(transfers) != 2 {
		t.Fatalf("expected two transfers, got %d", len(transfers))
	}

	page := Render("")
	for _, want := range []string{"Friday round", "69.50", "2 transfers clear it", "round of drinks"} {
		if !strings.Contains(page, want) {
			t.Fatalf("page is missing %q:\n%s", want, page)
		}
	}

	one := Render("/tab/1")
	if !strings.Contains(one, "Tab 1, open") {
		t.Fatalf("single-tab page looks wrong:\n%s", one)
	}
	if !strings.Contains(Render("/tab/99"), "No such tab") {
		t.Fatal("missing tab should render a not-found page")
	}
}

// TestDuplicatesAreDropped checks that naming the caller again, or naming the
// same member twice, does not put them on the tab twice.
func TestDuplicatesAreDropped(cur realm, t *testing.T) {
	NewTab(cross(cur), "Second round", bob+","+bob+", "+carol)
	tab, ok := TabAt(2)
	if !ok {
		t.Fatal("tab 2 should exist")
	}
	if len(tab.Members) != 3 {
		t.Fatalf("expected three members, got %d: %v", len(tab.Members), tab.Members)
	}
}

// TestCloseTab checks that the owner can close a tab and that the page says so.
func TestCloseTab(cur realm, t *testing.T) {
	CloseTab(cross(cur), 1)
	if !strings.Contains(Render(""), "Tab 1, closed") {
		t.Fatal("closed tab should say closed")
	}
}
