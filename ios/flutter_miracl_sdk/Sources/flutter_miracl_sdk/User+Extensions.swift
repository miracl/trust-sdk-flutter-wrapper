import MIRACLTrust

extension User {
    func toMUser() -> MUser {
        MUser(
            projectId: projectId,
            revoked: revoked,
            userId: userId,
            pinLength: Int64(pinLength),
            hashedMpinId: hashedMpinId
        )
    }   
}