///|
async test "issue priorities include Normal" {
  let redmine = @livetest.redmine()
  let priorities = redmine |> @enumerations.issue_priorities()
  assert_true(priorities.any(fn(p) { p.name == "Normal" }))
}

///|
async test "time entry activities are listed" {
  let redmine = @livetest.redmine()
  assert_false((redmine |> @enumerations.time_entry_activities()).is_empty())
}

///|
async test "document categories are listed" {
  let redmine = @livetest.redmine()
  assert_false((redmine |> @enumerations.document_categories()).is_empty())
}

///|
async test "an issue priority carries its seeded custom field value" {
  let redmine = @livetest.redmine()
  let priorities = redmine |> @enumerations.issue_priorities()
  guard priorities.search_by(p => p.name == "Urgent") is Some(urgent) else {
    fail("no Urgent priority")
  }
  guard priorities[urgent].custom_fields
    .unwrap_or([])
    .search_by(field => field.name == "redmoon Escalation")
    is Some(index) else {
    fail("redmoon Escalation is not seeded; run `task redmine:seed`")
  }
  assert_eq(
    priorities[urgent].custom_fields.unwrap()[index].value,
    Some(Single("page on-call")),
  )
}
