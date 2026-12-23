import Foundation

@main
struct InstrumentConnectionOperationSmoke {
    @MainActor
    static func main() async throws {
        try await verifiesBoundedRetryAndWaiters()
        try await verifiesOverallTimeout()
        print("PASS: connection operation bounded retry, shared waiters and total timeout")
    }

    @MainActor
    private static func verifiesBoundedRetryAndWaiters() async throws {
        let operation = InstrumentConnectionOperation(
            timeout: .seconds(2),
            maximumAttempts: 3,
            retryDelay: .milliseconds(5)
        )
        var attempts: [Int] = []
        operation.onAttempt = { attempt, _ in
            attempts.append(attempt)
            if attempt == 1 {
                operation.retry(after: InstrumentConnectionOperation.Failure.stopped("模拟首轮失败"))
            } else {
                operation.finish(.success(()))
            }
        }
        try await operation.waitForConnection { operation.start() }
        guard attempts == [1, 2], !operation.isActive else {
            throw SmokeFailure.assertion("重试次数或完成状态不正确：\(attempts)")
        }
    }

    @MainActor
    private static func verifiesOverallTimeout() async throws {
        let operation = InstrumentConnectionOperation(
            timeout: .milliseconds(40),
            maximumAttempts: 3,
            retryDelay: .milliseconds(5)
        )
        let result: Result<Void, Error> = await withCheckedContinuation { continuation in
            operation.onFinished = { continuation.resume(returning: $0) }
            operation.start()
        }
        guard case .failure(let error) = result,
              error is InstrumentConnectionOperation.Failure,
              !operation.isActive else {
            throw SmokeFailure.assertion("总超时没有按预期结束连接操作")
        }
    }
}

private enum SmokeFailure: Error {
    case assertion(String)
}
