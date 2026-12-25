-module(egql_nova_controller).
-moduledoc """
Nova controller functions for a GraphQL endpoint and the GraphiQL IDE.

Route them with `fun egql_nova_controller:graphql/1` for `POST` and
`fun egql_nova_controller:graphiql/1` for `GET`. A map under `context` in
the route's `extra_state` is passed to the resolvers as the execution
context.
""".

-export([graphql/1, graphiql/1]).

-doc """
Handle a GraphQL request.

Takes the body from the request's `json` key if a JSON plugin has decoded
it, otherwise decodes the raw `body` binary. The body must be a JSON object
with a string `query`; `variables` and `operationName` are optional.
Replies `{json, 200, #{}, Result}` with the result of `egql_nova:execute/3`
(GraphQL errors are reported inside that result), or `{json, 400, ...}` with
an error message if the body is not valid JSON, not an object, or has no
string `query`.
""".
-spec graphql(map()) -> {json, 200 | 400, map(), map()}.
graphql(#{json := Body} = Req) ->
    run(Body, Req);
graphql(#{body := RawBody} = Req) when is_binary(RawBody) ->
    try json:decode(RawBody) of
        Body -> run(Body, Req)
    catch
        error:_ -> bad_request()
    end.

-doc """
Return the GraphiQL IDE page as `{status, 200, Headers, Html}`.

The page loads React and GraphiQL from unpkg.com and sends its queries to
the path it was served from.
""".
-spec graphiql(map()) -> {status, 200, #{binary() => binary()}, binary()}.
graphiql(_Req) ->
    {status, 200, #{~"content-type" => ~"text/html"}, graphiql_html()}.

run(Body, Req) when is_map(Body) ->
    case maps:get(<<"query">>, Body, <<>>) of
        Query when is_binary(Query) ->
            {json, 200, #{}, egql_nova:execute(Query, Body, build_context(Req))};
        _ ->
            bad_request()
    end;
run(_Body, _Req) ->
    bad_request().

bad_request() ->
    {json, 400, #{}, #{errors => [#{message => ~"Expected a JSON object with a string query"}]}}.

build_context(Req) ->
    ExtraCtx =
        case Req of
            #{extra_state := #{context := C}} when is_map(C) -> C;
            _ -> #{}
        end,
    ExtraCtx.

graphiql_html() ->
    <<
        "<!DOCTYPE html>\n"
        "<html>\n"
        "<head>\n"
        "  <title>GraphiQL</title>\n"
        "  <style>\n"
        "    body { height: 100vh; margin: 0; overflow: hidden; }\n"
        "    #graphiql { height: 100vh; }\n"
        "  </style>\n"
        "  <script crossorigin src=\"https://unpkg.com/react@18/umd/react.production.min.js\"></script>\n"
        "  <script crossorigin src=\"https://unpkg.com/react-dom@18/umd/react-dom.production.min.js\"></script>\n"
        "  <link rel=\"stylesheet\" href=\"https://unpkg.com/graphiql/graphiql.min.css\" />\n"
        "  <script crossorigin src=\"https://unpkg.com/graphiql/graphiql.min.js\"></script>\n"
        "</head>\n"
        "<body>\n"
        "  <div id=\"graphiql\">Loading...</div>\n"
        "  <script>\n"
        "    const fetcher = GraphiQL.createFetcher({ url: window.location.pathname });\n"
        "    ReactDOM.createRoot(document.getElementById('graphiql'))\n"
        "      .render(React.createElement(GraphiQL, { fetcher }));\n"
        "  </script>\n"
        "</body>\n"
        "</html>"
    >>.
