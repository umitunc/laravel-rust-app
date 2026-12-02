use std::process::ExitCode;

use app::routes;
use laravel::prelude::*;

fn main() -> ExitCode {
    Application::configure()
        .with_routing(|routing, _| {
            routing.web(routes::web::routes);
        })
        .run()
}
