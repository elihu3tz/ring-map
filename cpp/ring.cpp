// Derived from source/saved/code(1).yaml; original snippets retained.
#include <array>
#include <cstdint>
#include <string_view>

constexpr int N = 22;

enum class ID : uint8_t {
    Aleph = 0,
    Bet,
    Gimel,
    Dalet,
    He,
    Vav,
    Zayin,
    Het,
    Tet,
    Yod,
    Kaf,
    Lamed,
    Mem,
    Nun,
    Samekh,
    Ayin,
    Pe,
    Tsadi,
    Qof,
    Resh,
    Shin,
    Tav
};

constexpr std::array<std::u8string_view, N> Labels = {
    u8"א", u8"ב", u8"ג", u8"ד",
    u8"ה", u8"ו", u8"ז", u8"ח",
    u8"ט", u8"י", u8"כ", u8"ל",
    u8"מ", u8"נ", u8"ס", u8"ע",
    u8"פ", u8"צ", u8"ק", u8"ר",
    u8"ש", u8"ת"
};

constexpr ID Left(ID id) {
    return static_cast<ID>(
        (static_cast<int>(id) + N - 1) % N
    );
}

constexpr ID Right(ID id) {
    return static_cast<ID>(
        (static_cast<int>(id) + 1) % N
    );
}

enum class Role : uint8_t {
    Member,
    Guard,
    Supervisor
};

struct RoleID {
    ID owner;
    ID target;
    Role role;
};

struct Member {
    ID id;

    ID left;
    ID right;

    std::array<RoleID, 2> guards;
    std::array<RoleID, 2> supervisors;
};

constexpr auto CreateMembers() {
    std::array<Member, N> members{};

    for (int i = 0; i < N; ++i) {
        ID self = static_cast<ID>(i);
        ID left = Left(self);
        ID right = Right(self);

        members[i] = Member{
            self,
            left,
            right,
            {{
                {self, left, Role::Guard},
                {self, right, Role::Guard}
            }},
            {{
                {self, left, Role::Supervisor},
                {self, right, Role::Supervisor}
            }}
        };
    }

    return members;
}

constexpr auto Members = CreateMembers();

struct FeedbackID {
    ID sender;
    ID peer;
    ID target;
};

struct Feedback {
    FeedbackID id;

    double senderResult;
    double peerResult;
    double deficit;
};

static_assert(N == 22);
static_assert(Left(ID::Aleph) == ID::Tav);
static_assert(Right(ID::Tav) == ID::Aleph);
constexpr bool verify_ring() {
    for (int i = 0; i < N; ++i) {
        const auto self = static_cast<ID>(i);
        const auto m = Members[i];
        if (m.id != self || Left(Right(self)) != self || Right(Left(self)) != self)
            return false;
        if (m.left != Left(self) || m.right != Right(self))
            return false;
        if (m.guards[0].owner != self || m.guards[0].target != m.left ||
            m.guards[1].owner != self || m.guards[1].target != m.right ||
            m.supervisors[0].owner != self || m.supervisors[0].target != m.left ||
            m.supervisors[1].owner != self || m.supervisors[1].target != m.right)
            return false;
        if (m.guards[0].role != Role::Guard || m.guards[1].role != Role::Guard ||
            m.supervisors[0].role != Role::Supervisor || m.supervisors[1].role != Role::Supervisor)
            return false;
    }
    return true;
}
static_assert(verify_ring());
int main() { return verify_ring() ? 0 : 1; }
