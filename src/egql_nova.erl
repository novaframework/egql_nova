-module(egql_nova).
-moduledoc """
Executes GraphQL documents against the schema loaded into
[egql](https://github.com/MarkoMin/egql).

The schema must already be loaded and validated with egql before any
query runs.
""".

-export([execute/2, execute/3]).

-doc "Execute `Query` with an empty context. Same as `execute(Query, Params, #{})`.".
-spec execute(binary(), map()) -> map().
execute(Query, Params) ->
    execute(Query, Params, #{}).

-doc """
Parse, type check, validate and execute a GraphQL document.

`Params` is the decoded request body; `<<"operationName">>` and
`<<"variables">>` are read from it when present (variables that are `null`
or not a map are treated as `#{}`). `Ctx` is passed to the resolvers with
`params` (the coerced variables) and `operation_name` added.

Returns the egql result map. Errors never raise: a parse error, a GraphQL
error thrown by egql, or any other runtime error is returned as
`#{errors => [...]}`. Runtime errors are also logged.
""".
-spec execute(binary(), map(), map()) -> map().
execute(Query, Params, Ctx) ->
    OpName = maps:get(<<"operationName">>, Params, undefined),
    Vars =
        case maps:get(<<"variables">>, Params, #{}) of
            null -> #{};
            V when is_map(V) -> V;
            _ -> #{}
        end,
    case graphql:parse(Query) of
        {ok, AST} ->
            try
                {ok, #{fun_env := FunEnv} = Checked} = graphql:type_check(AST),
                AST2 = checked_document(Checked),
                ok = graphql:validate(AST2),
                Coerced = graphql:type_check_params(FunEnv, OpName, Vars),
                ExecCtx = Ctx#{
                    params => Coerced,
                    operation_name => OpName
                },
                graphql:execute(ExecCtx, AST2)
            catch
                throw:{'$graphql_throw', Err} ->
                    #{errors => graphql:format_errors(Ctx, Err)};
                error:Reason:Stack ->
                    logger:error("egql error: ~p~n~p", [Reason, Stack]),
                    #{errors => [#{message => format_reason(Reason)}]}
            end;
        {error, Err} ->
            #{errors => [#{message => format_reason(Err)}]}
    end.

-spec checked_document(#{atom() => dynamic()}) -> graphql:ast().
checked_document(#{ast := AST}) ->
    AST.

format_reason(Reason) when is_binary(Reason) ->
    Reason;
format_reason(Reason) ->
    iolist_to_binary(io_lib:format("~p", [Reason])).
