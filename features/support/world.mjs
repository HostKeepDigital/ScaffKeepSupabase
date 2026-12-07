// Shared state and Supabase clients for each scenario.
// Runs against a throwaway local Supabase started by CI (or `npx supabase start`).
import { setWorldConstructor, After, setDefaultTimeout } from "@cucumber/cucumber";
import { createClient } from "@supabase/supabase-js";
import { randomUUID } from "node:crypto";

setDefaultTimeout(30_000);

const URL = process.env.SUPABASE_URL;
const ANON_KEY = process.env.SUPABASE_ANON_KEY;
const SERVICE_KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;

if (!URL || !ANON_KEY || !SERVICE_KEY) {
  throw new Error("Set SUPABASE_URL, SUPABASE_ANON_KEY and SUPABASE_SERVICE_ROLE_KEY (local stack only).");
}
// Safety: these tests create and delete data. Never point them at a hosted project.
if (!/^http:\/\/(127\.0\.0\.1|localhost)(:\d+)?/.test(URL)) {
  throw new Error(`Refusing to run integration tests against ${URL}: local Supabase only.`);
}

export const BUCKET = "compliance-documents";
const noSession = { auth: { persistSession: false, autoRefreshToken: false } };

class ScaffKeepWorld {
  constructor() {
    this.run = randomUUID().slice(0, 8);        // keeps each scenario's data separate
    this.admin = createClient(URL, SERVICE_KEY, noSession); // server role: setup only
    this.client = createClient(URL, ANON_KEY, noSession);   // acts as the person under test
    this.firms = {};       // firm name -> { accountId, userId, email, password }
    this.operatives = {};  // operative name -> { id, accountId }
    this.photos = {};      // operative name -> storage path
    this.userIds = [];
    this.result = null;    // { data, error } of the last attempted change
  }

  anonClient() {
    return createClient(URL, ANON_KEY, noSession);
  }
}

setWorldConstructor(ScaffKeepWorld);

// Remove everything this scenario created.
After(async function () {
  for (const path of Object.values(this.photos)) {
    await this.admin.storage.from(BUCKET).remove([path]);
  }
  for (const firm of Object.values(this.firms)) {
    await this.admin.from("accounts").delete().eq("id", firm.accountId);
  }
  for (const id of this.userIds) {
    await this.admin.auth.admin.deleteUser(id);
  }
});
