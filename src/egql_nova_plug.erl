-module(egql_nova_plug).

-moduledoc """
Plugin that adds a GraphQL execution context to the request.

Configure it with `#{context_fun => Fun}`, where `Fun` takes the request map
and returns a map. That map is merged into `context` in the request's
`extra_state`, which `egql_nova_controller:graphql/1` passes to the
resolvers.
""".

-export([pre_request/2, post_request/2]).

-doc """
Call `context_fun` with `Req` and merge the returned map into the
`context` map in `extra_state`, creating either if missing. Values from
`context_fun` override existing keys. Without a `context_fun` of arity 1 the
request is returned unchanged.
""".
-spec pre_request(map(), map()) -> {ok, map()}.
pre_request(Req, #{context_fun := Fun} = _Options) when is_function(Fun, 1) ->
    Ctx = Fun(Req),
    Req2 =
        case Req of
            #{extra_state := ES} when is_map(ES) ->
                ExistingCtx = maps:get(context, ES, #{}),
                Req#{extra_state => ES#{context => maps:merge(ExistingCtx, Ctx)}};
            _ ->
                Req#{extra_state => #{context => Ctx}}
        end,
    {ok, Req2};
pre_request(Req, _Options) ->
    {ok, Req}.

-doc "Does nothing; returns `{ok, Req}`.".
-spec post_request(map(), map()) -> {ok, map()}.
post_request(Req, _Options) ->
    {ok, Req}.
