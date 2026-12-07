// Guards the single Stripe switch and the plan <-> price mapping.
// If one of these fails, billing could charge the wrong amount or the wrong mode.
import { describe, it, expect } from "vitest";
import {
  USE_TEST_MODE,
  priceId,
  planFromPriceId,
} from "../base44/shared/stripeMode.ts";

const PLANS = ["crew", "contractor", "firm"];
const CYCLES = ["monthly", "annual"];

describe("Stripe mode switch", () => {
  // Deliberate tripwire: going live must be a conscious change to this test too.
  it("is in TEST mode (no real charges)", () => {
    expect(USE_TEST_MODE).toBe(true);
  });
});

describe("priceId", () => {
  it("returns a Stripe price for every plan and billing cycle", () => {
    for (const plan of PLANS) {
      for (const cycle of CYCLES) {
        expect(priceId(plan, cycle)).toMatch(/^price_/);
      }
    }
  });

  it("gives monthly and annual different prices for the same plan", () => {
    for (const plan of PLANS) {
      expect(priceId(plan, "monthly")).not.toBe(priceId(plan, "annual"));
    }
  });

  it("gives every plan/cycle a unique price", () => {
    const ids = PLANS.flatMap((p) => CYCLES.map((c) => priceId(p, c)));
    expect(new Set(ids).size).toBe(ids.length);
  });

  it("treats an unknown billing value as monthly", () => {
    expect(priceId("crew", "weekly")).toBe(priceId("crew", "monthly"));
  });

  it("returns undefined for an unknown plan", () => {
    expect(priceId("enterprise", "monthly")).toBeUndefined();
  });
});

describe("planFromPriceId", () => {
  it("maps every price back to the plan and cycle it came from", () => {
    for (const plan of PLANS) {
      for (const cycle of CYCLES) {
        expect(planFromPriceId(priceId(plan, cycle)!)).toEqual({
          plan,
          billing: cycle,
        });
      }
    }
  });

  it("returns undefined for a price it does not know", () => {
    expect(planFromPriceId("price_not_ours")).toBeUndefined();
  });
});
