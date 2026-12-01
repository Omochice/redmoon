///|
test "origins compare equal regardless of case and the default port" {
  assert_true(same_origin("HTTPS://Example.com:443", "https://example.com"))
  assert_true(same_origin("http://example.com:80", "http://example.com"))
  assert_false(same_origin("http://example.com", "https://example.com"))
  assert_false(same_origin("http://example.com:3000", "http://example.com"))
  assert_false(same_origin("https://example.com", "https://cdn.example.com"))
}

///|
test "an absolute URL splits into origin and target" {
  let url = parse_absolute_url("https://h.example:8443/a/b?x=1#frag").unwrap()
  assert_eq(url.origin, "https://h.example:8443")
  assert_eq(url.target, "/a/b?x=1")
  assert_eq(parse_absolute_url("https://h.example").unwrap().target, "/")
  assert_true(parse_absolute_url("ftp://h.example/a") is None)
  assert_true(parse_absolute_url("/relative") is None)
}

///|
test "a Location header resolves whether absolute, rooted, or relative" {
  let current : Location = {
    origin: "http://r.example",
    target: "/attachments/download/1/a.txt?k=v",
  }
  let resolve = fn(location) { resolve_location(current, location) }
  assert_eq(
    resolve("https://cdn.example/b?sig=1").unwrap().origin,
    "https://cdn.example",
  )
  assert_eq(resolve("//cdn.example/b").unwrap().origin, "http://cdn.example")
  assert_eq(resolve("//cdn.example/b").unwrap().target, "/b")
  assert_eq(resolve("/files/b.txt?z=1").unwrap().target, "/files/b.txt?z=1")
  assert_eq(resolve("b.txt").unwrap().target, "/attachments/download/1/b.txt")
  assert_eq(
    resolve("../2/b.txt").unwrap().target,
    "/attachments/download/2/b.txt",
  )
  assert_eq(
    resolve("?q=2").unwrap().target,
    "/attachments/download/1/a.txt?q=2",
  )
  assert_true(resolve("ftp://h/x") is None)
  assert_true(resolve("javascript:alert(1)") is None)
}

///|
test "only the default port is stripped, not trailing digits of the host" {
  assert_true(same_origin("https://10.0.0.34:443", "https://10.0.0.34"))
  assert_true(same_origin("http://10.0.0.80:80", "http://10.0.0.80"))
  assert_false(same_origin("http://10.0.0.80:80", "http://10.0.0.8:80"))
  assert_eq(normalize_origin("https://10.0.0.34:443"), "https://10.0.0.34")
}

///|
test "only a redirect naming one new location is followed" {
  let followed = [301, 302, 303, 307, 308]
  for status in [200, 204, 300, 301, 302, 303, 304, 305, 306, 307, 308, 404] {
    assert_eq(
      is_redirect_status(status),
      followed.contains(status),
      msg="status \{status}",
    )
  }
}

///|
test "a Location header with userinfo is refused" {
  let current : Location = { origin: "https://r.example", target: "/a", }
  assert_true(
    resolve_location(current, "https://user:pw@evil.example/x") is None,
  )
  assert_true(resolve_location(current, "//user@evil.example/x") is None)
}

///|
test "an empty Location header resolves to the current target, query included" {
  let current : Location = {
    origin: "http://r.example",
    target: "/attachments/download/1/a.txt?k=v",
  }
  let resolved = resolve_location(current, "").unwrap()
  assert_eq(resolved.origin, "http://r.example")
  assert_eq(resolved.target, "/attachments/download/1/a.txt?k=v")
}

///|
test "a dot segment at the end of a relative Location keeps the trailing slash" {
  let current : Location = {
    origin: "http://r.example",
    target: "/attachments/download/1/a.txt?k=v",
  }
  let resolve = fn(location) {
    resolve_location(current, location).unwrap().target
  }
  assert_eq(resolve("."), "/attachments/download/1/")
  assert_eq(resolve("./b.txt"), "/attachments/download/1/b.txt")
  assert_eq(resolve(".."), "/attachments/download/")
}

///|
test "a relative Location never climbs above the root" {
  let current : Location = {
    origin: "http://r.example",
    target: "/attachments/download/1/a.txt?k=v",
  }
  assert_eq(resolve_location(current, "../../../../../x").unwrap().target, "/x")
}

///|
test "a Location that begins with a colon is a relative path" {
  let current : Location = {
    origin: "http://r.example",
    target: "/attachments/download/1/a.txt?k=v",
  }
  assert_eq(
    resolve_location(current, ":x").unwrap().target,
    "/attachments/download/1/:x",
  )
}

///|
test "an absolute URL without a host is refused" {
  assert_true(parse_absolute_url("http:///a") is None)
  assert_true(parse_absolute_url("https://?x") is None)
}

///|
test "the fragment of a relative Location is dropped" {
  let current : Location = {
    origin: "http://r.example",
    target: "/attachments/download/1/a.txt?k=v",
  }
  let resolved = resolve_location(current, "b.txt#frag").unwrap()
  assert_eq(resolved.target, "/attachments/download/1/b.txt")
}
