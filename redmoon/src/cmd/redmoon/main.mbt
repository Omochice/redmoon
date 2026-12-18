///|
extern "C" fn exit(code : Int32) = "exit"

///|
async fn run() -> Unit {
  let store = @cli.OsKeyring::new()
  match @cli.parse_arguments() {
    Serve(endpoint~, read_only~, plugins~) =>
      @cli.run_serve(endpoint, read_only, plugins, store)
    Login(endpoint~) => {
      let account = @cli.run_login(endpoint, store, async fn() {
        @getpass.read_secret("Redmine API key: ") catch {
          // getpass delivers Ctrl-C as a cancellation instead of SIGINT,
          // so exit with the status a shell gives an interrupted command
          // rather than report the cancellation as an error.
          Cancelled => {
            exit(130)
            panic()
          }
          error => raise error
        }
      })
      eprintln("Stored API key for \{account}.")
    }
    Logout(endpoint~) => {
      let account = @cli.run_logout(endpoint, store)
      eprintln("Removed API key for \{account}.")
    }
    List => {
      let endpoints = @cli.run_list(store)
      if endpoints.is_empty() {
        eprintln("No stored credentials.")
      }
      for endpoint in endpoints {
        println(endpoint)
      }
    }
  }
}

///|
async fn main {
  run() catch {
    error => {
      eprintln("error: \{error}")
      exit(1)
    }
  }
}
