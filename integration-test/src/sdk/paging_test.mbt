///|
async test "a limit caps a list" {
  let redmine = @livetest.redmine()
  let limit = 3
  let probes = []
  defer (for probe in probes {
    @livetest.delete_probe_issue(redmine, probe)
  })
  // One probe more than the limit, so the cap is what stops the list whatever else the instance holds.
  for i = 0; i <= limit; i = i + 1 {
    probes.push(@livetest.create_probe_issue(redmine, "redmoon-limit-\{i}"))
  }
  let issues = redmine
    |> @issues.list(@issues.ListQuery::new(status_id=All), limit~)
  assert_eq(issues.length(), limit)
}

///|
fn distinct_ids(issues : Array[@issues.Issue]) -> Set[Int32] {
  Set::from_array(issues.map(issue => issue.id))
}

///|
async test "a list spanning more than one page returns each issue once" {
  let redmine = @livetest.redmine()
  // Redmine serves at most 100 items a page, so one probe more forces a second page.
  let page_size = 100
  let probes = []
  defer (for probe in probes {
    @livetest.delete_probe_issue(redmine, probe)
  })
  for i = 0; i <= page_size; i = i + 1 {
    probes.push(@livetest.create_probe_issue(redmine, "redmoon-page-\{i}"))
  }
  let query = @issues.ListQuery::new(status_id=All, project_id=1)
  let every = redmine |> @issues.list(query)
  let every_id = distinct_ids(every)
  assert_eq(every_id.length(), every.length())
  assert_true(probes.iter().all(probe => every_id.contains(probe)))
  let limit = page_size + 1
  let capped = redmine |> @issues.list(query, limit~)
  assert_eq(capped.length(), limit)
  assert_eq(distinct_ids(capped).length(), limit)
}
