///|
/// The id of the seeded custom field `name`, which only an administrator's client can look up.
/// The id is looked up rather than fixed because the seed order decides it.
pub async fn seeded_custom_field(
  redmine : @redmine.Redmine,
  name : String,
) -> Int32 {
  guard @redmine.send(redmine, Get, ["custom_fields.json"])
    is { "custom_fields": Array(fields), .. } else {
    fail("no custom_fields listing")
  }
  for field in fields {
    if field is { "id": Number(id, ..), "name": String(found), .. } &&
      found == name {
      return id.to_int()
    }
  }
  fail("custom field \{name} is not seeded; run `task redmine:seed`")
}
