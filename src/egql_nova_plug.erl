-module(egql_nova_plug).

-moduledoc """
Plugin that adds a GraphQL execution context to the request.

Configure it with `#{context_fun => Fun}`, where `Fun` takes the request map
and returns a map. That map is merged into `context` in the request's
`extra_state`, which `egql_nova_controller:graphql/1` passes to the
resolvers.
""".

-behaviour(nova_plugin).

-export([pre_request/4, post_request/4, plugin_info/0]).

-doc """
Call `context_fun` with `Req` and merge the returned map into the
`context` map in `extra_state`, creating either if missing. Values from
`context_fun` override existing keys. Without a `context_fun` of arity 1 the
request is returned unchanged.
""".
-spec pre_request(map(), term(), map(), term()) -> {ok, map(), term()}.
pre_request(Req, _Env, #{context_fun := Fun}, State) when is_function(Fun, 1) ->
    Ctx = Fun(Req),
    Req2 =
        case Req of
            #{extra_state := ES} when is_map(ES) ->
                ExistingCtx = maps:get(context, ES, #{}),
                Req#{extra_state => ES#{context => maps:merge(ExistingCtx, Ctx)}};
            _ ->
                Req#{extra_state => #{context => Ctx}}
        end,
    {ok, Req2, State};
pre_request(Req, _Env, _Options, State) ->
    {ok, Req, State}.

-doc "Does nothing; returns `{ok, Req, State}`.".
-spec post_request(map(), term(), map(), term()) -> {ok, map(), term()}.
post_request(Req, _Env, _Options, State) ->
    {ok, Req, State}.

-doc "Return the plugin's title, description and options.".
-spec plugin_info() ->
    #{
        title := binary(),
        version := binary(),
        url := binary(),
        authors := [binary()],
        description := binary(),
        options := [{atom(), binary()}]
    }.
plugin_info() ->
    #{
        title => ~"egql_nova context plugin",
        version => version(),
        url => ~"https://github.com/novaframework/egql_nova",
        authors => [~"novaframework"],
        description => ~"Adds a GraphQL execution context to the request.",
        options => [
            {context_fun, ~"Fun taking the request and returning a map merged into the context"}
        ]
    }.

version() ->
    case application:get_key(egql_nova, vsn) of
        {ok, Vsn} -> list_to_binary(Vsn);
        undefined -> ~"unknown"
    end.
