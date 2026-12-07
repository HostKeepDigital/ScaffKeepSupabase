// Step definitions for features/firm_isolation.feature
import { Given, When, Then } from "@cucumber/cucumber";
import assert from "node:assert/strict";
import { BUCKET } from "../support/world.mjs";

// ---------- helpers ----------
function must({ data, error }, what) {
  if (error) throw new Error(`${what} failed: ${error.message}`);
  return data;
}
function firm(world, name) {
  const f = world.firms[name];
  assert.ok(f, `Unknown firm "${name}" - add it with a Given step first`);
  return f;
}
function operative(world, name) {
  const o = world.operatives[name];
  assert.ok(o, `Unknown operative "${name}" - add it with a Given step first`);
  return o;
}
function signedInFirm(world) {
  assert.ok(world.me, "No one is signed in - add a 'When I sign in' step first");
  return world.me;
}

// ---------- Given: set up data with the server role ----------
Given("a firm {string} with an operative {string}", async function (firmName, operativeName) {
  const email = `owner-${this.run}-${Object.keys(this.firms).length}@test.invalid`;
  const password = `Pw-${this.run}-${Math.random().toString(36).slice(2)}`;

  const { user } = must(
    await this.admin.auth.admin.createUser({ email, password, email_confirm: true }),
    "create user",
  );
  this.userIds.push(user.id);

  const account = must(
    await this.admin.from("accounts").insert({ company_name: firmName, owner_user_id: user.id }).select().single(),
    "create firm",
  );
  must(await this.admin.from("profiles").insert({ user_id: user.id, account_id: account.id }), "link user to firm");
  this.firms[firmName] = { accountId: account.id, userId: user.id, email, password };

  const op = must(
    await this.admin.from("operatives").insert({ account_id: account.id, full_name: operativeName }).select().single(),
    "create operative",
  );
  this.operatives[operativeName] = { id: op.id, accountId: account.id };
});

Given("{string} has a {string} document with a photo", async function (operativeName, docType) {
  const op = operative(this, operativeName);
  const path = `${op.accountId}/${op.id}/${this.run}-card.jpg`;
  const jpeg = new Blob([Uint8Array.from([0xff, 0xd8, 0xff, 0xd9])], { type: "image/jpeg" });

  must(await this.admin.storage.from(BUCKET).upload(path, jpeg, { contentType: "image/jpeg" }), "upload photo");
  this.photos[operativeName] = path;

  must(
    await this.admin.from("compliance_documents").insert({
      account_id: op.accountId, operative_id: op.id, document_type: docType, storage_path: path,
    }),
    "create document",
  );
});

// ---------- When: act as the person under test ----------
When("I sign in as a user from {string}", async function (firmName) {
  const f = firm(this, firmName);
  this.client = this.anonClient();
  must(await this.client.auth.signInWithPassword({ email: f.email, password: f.password }), "sign in");
  this.me = f;
});

When("I am not signed in", function () {
  this.client = this.anonClient();
  this.me = null;
});

When("I try to rename the operative {string} to {string}", async function (name, newName) {
  this.result = await this.client.from("operatives").update({ full_name: newName }).eq("id", operative(this, name).id).select();
});

When("I try to delete the operative {string}", async function (name) {
  this.result = await this.client.from("operatives").delete().eq("id", operative(this, name).id).select();
});

When("I try to add an operative {string} to {string}", async function (name, firmName) {
  this.result = await this.client.from("operatives")
    .insert({ account_id: firm(this, firmName).accountId, full_name: name }).select();
});

When("I add an operative {string} to my firm", async function (name) {
  this.result = await this.client.from("operatives")
    .insert({ account_id: signedInFirm(this).accountId, full_name: name }).select();
});

When("I try to set my subscription to {string}", async function (status) {
  this.result = await this.client.from("accounts")
    .update({ subscription_status: status }).eq("id", signedInFirm(this).accountId).select();
});

When("I rename my firm to {string}", async function (newName) {
  this.result = await this.client.from("accounts")
    .update({ company_name: newName }).eq("id", signedInFirm(this).accountId).select();
});

When("I try to move myself into {string}", async function (firmName) {
  this.result = await this.client.from("profiles")
    .update({ account_id: firm(this, firmName).accountId }).eq("user_id", signedInFirm(this).userId).select();
});

When("I try to create an upload link for {string}", async function (name) {
  const op = operative(this, name);
  this.result = await this.client.from("upload_invites")
    .insert({ account_id: op.accountId, operative_id: op.id, token_hash: `fake-${this.run}` }).select();
});

// ---------- Then: check the outcome ----------
Then("I can see {int} firm(s)", async function (count) {
  const data = must(await this.client.from("accounts").select("id"), "list firms");
  assert.equal(data.length, count);
});

Then("I can see the operative {string}", async function (name) {
  const data = must(await this.client.from("operatives").select("id").eq("full_name", name), "list operatives");
  assert.equal(data.length, 1, `Expected to see "${name}"`);
});

Then("I cannot see the operative {string}", async function (name) {
  const data = must(await this.client.from("operatives").select("id").eq("id", operative(this, name).id), "list operatives");
  assert.equal(data.length, 0, `Should not see "${name}"`);
});

Then("I can see {int} document(s) for {string}", async function (count, name) {
  const data = must(
    await this.client.from("compliance_documents").select("id").eq("operative_id", operative(this, name).id),
    "list documents",
  );
  assert.equal(data.length, count);
});

Then("I cannot see any documents for {string}", async function (name) {
  const data = must(
    await this.client.from("compliance_documents").select("id").eq("operative_id", operative(this, name).id),
    "list documents",
  );
  assert.equal(data.length, 0, `Should not see documents for "${name}"`);
});

Then("I can download the photo for {string}", async function (name) {
  const { data, error } = await this.client.storage.from(BUCKET).download(this.photos[name]);
  assert.ok(!error && data, `Expected to download the photo: ${error?.message}`);
});

Then("I cannot download the photo for {string}", async function (name) {
  const { data, error } = await this.client.storage.from(BUCKET).download(this.photos[name]);
  assert.ok(error || !data, `Should not be able to download the photo for "${name}"`);
});

Then("the operative {string} is unchanged", async function (name) {
  const op = operative(this, name);
  const row = must(await this.admin.from("operatives").select("full_name").eq("id", op.id).maybeSingle(), "read operative");
  assert.ok(row, `"${name}" was deleted`);
  assert.equal(row.full_name, name, `"${name}" was renamed to "${row.full_name}"`);
});

Then("the change is refused", function () {
  const { data, error } = this.result;
  assert.ok(error || (Array.isArray(data) && data.length === 0), "Expected the change to be refused, but it went through");
});

Then("the change is saved", function () {
  const { data, error } = this.result;
  assert.ok(!error, `Expected the change to be saved: ${error?.message}`);
  assert.ok(Array.isArray(data) && data.length === 1, "Expected exactly one row to change");
});

Then("I cannot see any operatives", async function () {
  const { data, error } = await this.client.from("operatives").select("id");
  assert.ok(error || data.length === 0, "Logged-out visitor could see operatives");
});

Then("I cannot see any documents", async function () {
  const { data, error } = await this.client.from("compliance_documents").select("id");
  assert.ok(error || data.length === 0, "Logged-out visitor could see documents");
});
