# Roblox Debugging Playbook

## Script Does Not Run

1. Confirm the instance is enabled and placed in a container that runs the intended script type.
2. Confirm `RunContext`, client/server expectations, and play-test mode.
3. Inspect Output and Script Analysis before editing code.
4. Check paths, object names, initialization order, and dependencies that might yield or fail.

## Client-Server Failure

1. Record where the call begins and which remote direction it uses.
2. Test with server and at least one client; add a second client for replication or ownership issues.
3. Confirm the server validates payloads and owns the canonical state.
4. Check replication location and network ownership before introducing synchronization loops.

## Intermittent or Timing Failure

1. Find yields, callbacks, deferred events, repeated connections, and destruction paths.
2. Replace blind delays with an explicit condition or event where the documented API permits it.
3. Check cancellation and cleanup for delayed work.
4. Inspect scheduler and multithreading documentation before changing concurrency behavior.

## Persistence or Service Failure

1. Verify Studio/API-service prerequisites and service error output.
2. Follow documented error-handling, retry, and update patterns.
3. Avoid trusting client-provided currency, inventory, ownership, or save data.
4. Make operations idempotent where retries can duplicate results.

## Performance or Memory Regression

1. Measure first with the documented profiler or diagnostics.
2. Identify work by execution side, frequency, allocation behavior, and instance count.
3. Check connection/object cleanup and expensive loops before changing algorithms.
4. Validate any parallel or native-code-generation change against documented limitations and thread safety.

## UI or Input Defect

1. Test keyboard/mouse, touch, and controller behavior as applicable.
2. Test varied screen sizes and safe-area behavior.
3. Check text filtering and focus/input capture for user text.
4. Prefer layout constraints and responsive sizing over device-specific hard-coded positions.
