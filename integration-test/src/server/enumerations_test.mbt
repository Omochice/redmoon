///|
async test "enumerations come from a real Redmine" {
  let redmine = @livetest.redmine()
  let tools = [@tools.enumerations_tool(redmine)]
  let called = call_tool(tools, "redmine_enumerations", {
    "list_issue_priorities": {},
  })
  assert_eq(called.is_error, false)
  assert_true(called.text.contains("\"name\":\"Normal\""))
  let offline = @redmine.new(endpoint="http://127.0.0.1:1", api_key="unused")
  let denied = call_tool(
    [@tools.enumerations_tool(offline)],
    "redmine_enumerations",
    { "list_issue_priorities": {} },
  )
  assert_eq(denied.is_error, true)
  assert_true(denied.text.contains("\"status\":0"))
}

///|
async test "an issue priority's custom field value comes through the tool" {
  let redmine = @livetest.redmine()
  let escalation = @livetest.seeded_custom_field(redmine, "redmoon Escalation")
  let called = call_tool(
    [@tools.enumerations_tool(redmine)],
    "redmine_enumerations",
    { "list_issue_priorities": {} },
  )
  assert_eq(called.is_error, false, msg=called.text)
  guard @json.parse(called.text) is Array(priorities) else {
    fail("no priorities in \{called.text}")
  }
  guard priorities.search_by(p => p is { "name": "Urgent", .. }) is Some(urgent) else {
    fail("no Urgent priority in \{called.text}")
  }
  assert_eq(shown_custom_value(priorities[urgent], escalation), "page on-call")
}
