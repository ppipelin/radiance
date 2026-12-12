//! This module provides functions types for pieces, colors and bitboards related components

const position = @import("position.zig");
const std = @import("std");
const tables = @import("tables.zig");

pub const major = 5;
pub const minor = 0;
pub const patch = 0;

pub fn computeVersion() []const u8 {
    if (minor == 0 and patch == 0) {
        return std.fmt.comptimePrint("{d}", .{major});
    } else if (patch == 0) {
        return std.fmt.comptimePrint("{d}.{d}", .{ major, minor });
    } else {
        return std.fmt.comptimePrint("{d}.{d}.{d}", .{ major, minor, patch });
    }
}

////// Chess //////

pub const board_size: comptime_int = 8;
pub const board_size2 = board_size * board_size;

// zig fmt: off
pub const square_to_str = [_][]const u8{
    "a1", "b1", "c1", "d1", "e1", "f1", "g1", "h1",
    "a2", "b2", "c2", "d2", "e2", "f2", "g2", "h2",
    "a3", "b3", "c3", "d3", "e3", "f3", "g3", "h3",
    "a4", "b4", "c4", "d4", "e4", "f4", "g4", "h4",
    "a5", "b5", "c5", "d5", "e5", "f5", "g5", "h5",
    "a6", "b6", "c6", "d6", "e6", "f6", "g6", "h6",
    "a7", "b7", "c7", "d7", "e7", "f7", "g7", "h7",
    "a8", "b8", "c8", "d8", "e8", "f8", "g8", "h8",
    "none"
};
// zig fmt: on

pub const Square = enum(u8) {
    // zig fmt: off
    a1, b1, c1, d1, e1, f1, g1, h1,
    a2, b2, c2, d2, e2, f2, g2, h2,
    a3, b3, c3, d3, e3, f3, g3, h3,
    a4, b4, c4, d4, e4, f4, g4, h4,
    a5, b5, c5, d5, e5, f5, g5, h5,
    a6, b6, c6, d6, e6, f6, g6, h6,
    a7, b7, c7, d7, e7, f7, g7, h7,
    a8, b8, c8, d8, e8, f8, g8, h8,
    none,
    // zig fmt: on

    pub inline fn inc(self: *Square) *Square {
        self.* = @fromBackingInt(@intCast(self.index() + 1));
        return self;
    }

    pub inline fn add(self: Square, d: Direction) Square {
        return @fromBackingInt(@intCast(@as(i9, self.index()) + d.index()));
    }

    pub inline fn sub(self: Square, d: Direction) Square {
        return @fromBackingInt(@intCast(@as(i9, self.index()) - d.index()));
    }

    pub inline fn rank(self: Square) Rank {
        return @fromBackingInt(@intCast(self.index() >> 3));
    }

    pub inline fn file(self: Square) File {
        return @fromBackingInt(@intCast(self.index() & 0b111));
    }

    pub inline fn diagonal(self: Square) u4 {
        return 7 + @as(u4, self.rank().index()) - @as(u4, self.file().index());
    }

    pub inline fn antiDiagonal(self: Square) u4 {
        return @as(u4, self.rank().index()) + @as(u4, self.file().index());
    }

    pub inline fn index(self: Square) u8 {
        return @backingInt(self);
    }

    pub inline fn relativeSquare(self: Square, col: Color) Square {
        std.debug.assert(self != Square.none);
        if (col.isWhite()) {
            return self;
        } else {
            return @fromBackingInt(@intCast(@as(u8, self.rank().relativeRank(col).index()) * board_size + @as(u8, self.file().index())));
        }
    }

    pub inline fn sqToBB(self: Square) Bitboard {
        const sq: u6 = @intCast(@backingInt(self));
        return intToBB(sq);
    }

    pub inline fn intToBB(sq: u6) Bitboard {
        return @shlExact(@as(Bitboard, 1), sq);
    }

    pub inline fn str(self: Square) []const u8 {
        return square_to_str[self.index()];
    }
};

pub const Direction = enum(i8) {
    north = board_size,
    south = -board_size,
    // south = -@intFromEnum(Direction.north),
    east = 1,
    west = -1,
    // west = -@intFromEnum(Direction.east),

    north_east = 9,
    south_east = -7,
    north_west = 7,
    south_west = -9,

    // north_east = @intFromEnum(Direction.north) + @intFromEnum(Direction.east),
    // south_east = @intFromEnum(Direction.south) + @intFromEnum(Direction.east),
    // north_west = @intFromEnum(Direction.north) + @intFromEnum(Direction.west),
    // south_west = @intFromEnum(Direction.south) + @intFromEnum(Direction.west),

    // double push
    north_north = 16,
    south_south = -16,
    // north_north = @intFromEnum(Direction.north) * 2,
    // south_south = @intFromEnum(Direction.south) * 2,

    pub inline fn index(self: Direction) i8 {
        return @backingInt(self);
    }

    pub inline fn relativeDir(self: Direction, col: Color) Direction {
        return if (col.isWhite()) self else @fromBackingInt(@intCast(-self.index()));
    }
};

pub const File = enum(u3) {
    fa,
    fb,
    fc,
    fd,
    fe,
    ff,
    fg,
    fh,

    pub inline fn index(self: File) u3 {
        return @backingInt(self);
    }
};

pub const Rank = enum(u3) {
    r1,
    r2,
    r3,
    r4,
    r5,
    r6,
    r7,
    r8,

    pub inline fn index(self: Rank) u3 {
        return @backingInt(self);
    }

    pub inline fn relativeRank(self: Rank, col: Color) Rank {
        return if (col.isWhite()) self else @fromBackingInt(@intCast(Rank.r8.index() - self.index()));
    }
};

pub const PieceType = enum(u3) {
    none,
    pawn,
    knight,
    bishop,
    rook,
    queen,
    king,

    pub inline fn nb() comptime_int {
        return 7;
    }

    pub inline fn index(self: PieceType) u3 {
        return @backingInt(self);
    }

    pub inline fn isSliding(self: PieceType) bool {
        return self == PieceType.bishop or self == PieceType.rook or self == PieceType.queen;
    }

    pub inline fn isSlidingDiag(self: PieceType) bool {
        return self == PieceType.bishop or self == PieceType.queen;
    }

    pub inline fn isSlidingOrth(self: PieceType) bool {
        return self == PieceType.rook or self == PieceType.queen;
    }

    pub inline fn pieceTypeToPiece(self: PieceType, color: Color) Piece {
        std.debug.assert(self != PieceType.none);
        return switch (self) {
            PieceType.pawn => if (color.isWhite()) Piece.w_pawn else Piece.b_pawn,
            PieceType.knight => if (color.isWhite()) Piece.w_knight else Piece.b_knight,
            PieceType.bishop => if (color.isWhite()) Piece.w_bishop else Piece.b_bishop,
            PieceType.rook => if (color.isWhite()) Piece.w_rook else Piece.b_rook,
            PieceType.queen => if (color.isWhite()) Piece.w_queen else Piece.b_queen,
            PieceType.king => if (color.isWhite()) Piece.w_king else Piece.b_king,
            else => Piece.none,
        };
    }

    pub fn list() []const PieceType {
        const all_piece_types = [_]PieceType{ .king, .queen, .rook, .bishop, .knight, .pawn };

        return all_piece_types[0..];
    }
};

pub const Piece = enum(u8) {
    none,
    b_pawn,
    b_knight,
    b_bishop,
    b_rook,
    b_queen,
    b_king,
    w_pawn,
    w_knight,
    w_bishop,
    w_rook,
    w_queen,
    w_king,

    pub inline fn nb() comptime_int {
        return 13;
    }

    pub inline fn index(self: Piece) u8 {
        return @backingInt(self);
    }

    pub inline fn value(self: Piece) u8 {
        return switch (self) {
            .none => ' ',
            .b_pawn => 'p',
            .b_knight => 'n',
            .b_bishop => 'b',
            .b_rook => 'r',
            .b_queen => 'q',
            .b_king => 'k',
            .w_pawn => 'P',
            .w_knight => 'N',
            .w_bishop => 'B',
            .w_rook => 'R',
            .w_queen => 'Q',
            .w_king => 'K',
        };
    }

    pub inline fn pieceToPieceType(self: Piece) PieceType {
        return switch (self) {
            Piece.b_pawn, Piece.w_pawn => PieceType.pawn,
            Piece.b_knight, Piece.w_knight => PieceType.knight,
            Piece.b_bishop, Piece.w_bishop => PieceType.bishop,
            Piece.b_rook, Piece.w_rook => PieceType.rook,
            Piece.b_queen, Piece.w_queen => PieceType.queen,
            Piece.b_king, Piece.w_king => PieceType.king,
            else => PieceType.none,
        };
    }

    pub inline fn pieceToColor(self: Piece) Color {
        std.debug.assert(self != Piece.none);
        return @fromBackingInt(@intCast(@intFromBool(self.value() < 'a')));
    }

    /// Find char c in arr
    pub inline fn firstIndex(c: u8) !Piece {
        for (std.enums.values(Piece)) |i| {
            if (i.value() == c) {
                return i;
            }
        }
        return error.UnknownPiece;
    }
};

pub const DirtyPiece = struct {
    // Stay .none for promotion
    piece: Piece,
    from: Square,
    to: Square,

    remove_piece: Piece,
    remove_square: Square,

    add_piece: Piece,
    add_square: Square,

    // Used for promo capture
    remove_additional_piece: Piece,
    remove_additional_square: Square,

    /// A none DirtyPiece
    pub const none: DirtyPiece = .{
        .piece = .none,
        .from = .none,
        .to = .none,
        .remove_piece = .none,
        .remove_square = .none,
        .add_piece = .none,
        .add_square = .none,
        .remove_additional_piece = .none,
        .remove_additional_square = .none,
    };
};

pub const Color = enum(u1) {
    black,
    white,

    pub inline fn nb() comptime_int {
        return 2;
    }

    pub inline fn index(self: Color) u1 {
        return @backingInt(self);
    }

    pub inline fn invert(self: Color) Color {
        return @fromBackingInt(@intCast(self.index() ^ 1));
    }

    pub inline fn isWhite(self: Color) bool {
        return self == Color.white;
    }
};

/// Chess move described like in https://www.chessprogramming.org/Encoding_Moves
// Bitpack Struct makes it fit into a 16-bit integer.
pub const Move = bitpack struct(u16) {
    flags: u4 = MoveFlags.quiet.index(),
    from: u6,
    to: u6,

    /// A none Move
    pub const none: Move = .{
        .from = 0,
        .to = 0,
    };

    pub inline fn init(flags: MoveFlags, from: Square, to: Square) Move {
        return Move{ .flags = flags.index(), .from = @intCast(from.index()), .to = @intCast(to.index()) };
    }

    pub inline fn initFromStr(pos: *const position.Position, str: []const u8) !Move {
        if ((str[0] - 'a' >= board_size or str[1] - '1' >= board_size or str[2] - 'a' >= board_size or str[3] - '1' >= board_size))
            return error.MoveBeyondBoard;

        var from: Square = @fromBackingInt(@intCast((str[0] - 'a') + (str[1] - '1') * board_size));
        var to: Square = @fromBackingInt(@intCast((str[2] - 'a') + (str[3] - '1') * board_size));
        const from_piece: Piece = pos.board[from.index()];
        const to_piece: Piece = pos.board[to.index()];

        var flags: u4 = 0;
        if (to_piece != Piece.none)
            flags |= MoveFlags.capture.index();

        if (str.len == 5) {
            // The promotion piece character must be lowercased
            const c: u8 = std.ascii.toLower(str[4]);
            flags |= 0b1000;
            switch (c) {
                'n' => flags |= 0x0,
                'b' => flags |= 0x1,
                'r' => flags |= 0x2,
                'q' => flags |= 0x3,
                else => return error.UnknownPromotion,
            }
        }

        if (from_piece.pieceToPieceType() == PieceType.king) {
            // Standard, caslting is done by targeting the square
            if (from == Square.e1.relativeSquare(pos.state.turn) and to == Square.g1.relativeSquare(pos.state.turn)) {
                flags = MoveFlags.oo.index();
            } else if (from == Square.e1.relativeSquare(pos.state.turn) and to == Square.c1.relativeSquare(pos.state.turn)) {
                flags = MoveFlags.ooo.index();
            }
            // Chess960, castling is done by targeting the friendly rook
            if (to_piece.pieceToPieceType() == PieceType.rook and to_piece.pieceToColor() == from_piece.pieceToColor() and to.index() > from.index()) {
                flags = MoveFlags.oo.index();
            } else if (to_piece.pieceToPieceType() == PieceType.rook and to_piece.pieceToColor() == from_piece.pieceToColor() and to.index() < from.index()) {
                flags = MoveFlags.ooo.index();
            }
        } else if (from_piece.pieceToPieceType() == PieceType.pawn) {
            if (from.file() != to.file()) {
                if (to_piece == Piece.none) {
                    flags |= MoveFlags.en_passant.index();
                }
            } else if (@abs(@as(i16, from.index()) - @as(i16, to.index())) == board_size * 2) {
                flags = MoveFlags.double_push.index();
            }
        }

        return Move.init(@fromBackingInt(@intCast(flags)), from, to);
    }

    pub inline fn getFlags(self: Move) MoveFlags {
        return @fromBackingInt(@intCast(self.flags));
    }

    pub inline fn getFrom(self: Move) Square {
        return @fromBackingInt(@intCast(self.from));
    }

    pub inline fn getTo(self: Move) Square {
        return @fromBackingInt(@intCast(self.to));
    }

    pub inline fn getFromTo(self: Move) u12 {
        const bits: u16 = @bitCast(self);
        return @intCast(bits >> 4);
    }

    pub inline fn isCastle(self: Move) bool {
        return self.flags ^ 0x2 <= 1;
    }

    pub inline fn isCapture(self: Move) bool {
        return (self.flags == 4) or (self.flags == 5) or (self.flags >= 12 and self.flags <= 15);
    }

    pub inline fn isEnPassant(self: Move) bool {
        return self.flags == 5;
    }

    pub inline fn isPromotion(self: Move) bool {
        return (self.flags >> 3) > 0;
    }

    pub inline fn equalsTo(self: Move, other: Move) bool {
        return self.from == other.from and self.to == other.to;
    }

    pub const MoveSortContext = struct {
        items: []Move,
        scores: []Value,

        pub fn swap(ctx: @This(), a: usize, b: usize) void {
            std.mem.swap(Value, &ctx.scores[a], &ctx.scores[b]);
            return std.mem.swap(Move, &ctx.items[a], &ctx.items[b]);
        }

        pub fn lessThan(ctx: @This(), a: usize, b: usize) bool {
            // Assert there were no undefined value
            std.debug.assert(ctx.scores[a] <= tables.max_history + 4000);
            std.debug.assert(ctx.scores[b] <= tables.max_history + 4000);
            return ctx.scores[a] > ctx.scores[b];
        }
    };

    pub inline fn generateMove(comptime flag: MoveFlags, from: Square, to_: Bitboard, list: []Move, len: *usize) void {
        var to: Bitboard = to_;
        // Only Square.none is out of u6
        while (to != 0) {
            list[len.*] = Move.init(flag, from, popLsb(&to));
            len.* += 1;
        }
    }

    pub inline fn generateMovePromotion(comptime flag: MoveFlags, from: Square, to_: Bitboard, list: []Move, len: *usize) void {
        var to = to_;
        // Only Square.none is out of u6
        while (to != 0) {
            const sq: Square = popLsb(&to);
            if (flag == MoveFlags.capture) {
                list[len.*] = Move.init(MoveFlags.prc_queen, from, sq);
                list[len.* + 1] = Move.init(MoveFlags.prc_rook, from, sq);
                list[len.* + 2] = Move.init(MoveFlags.prc_bishop, from, sq);
                list[len.* + 3] = Move.init(MoveFlags.prc_knight, from, sq);
            } else {
                list[len.*] = Move.init(MoveFlags.pr_queen, from, sq);
                list[len.* + 1] = Move.init(MoveFlags.pr_rook, from, sq);
                list[len.* + 2] = Move.init(MoveFlags.pr_bishop, from, sq);
                list[len.* + 3] = Move.init(MoveFlags.pr_knight, from, sq);
            }
            len.* += 4;
        }
    }

    pub inline fn generateMoveFrom(comptime flag: MoveFlags, from_: Bitboard, to: Square, list: []Move, len: *usize) void {
        var from: Bitboard = from_;
        // Only Square.none is out of u6
        while (from != 0) {
            list[len.*] = Move.init(flag, popLsb(&from), to);
            len.* += 1;
        }
    }

    pub inline fn generateMoveFromPromotion(comptime flag: MoveFlags, from_: Bitboard, to: Square, list: []Move, len: *usize) void {
        var from: Bitboard = from_;
        // Only Square.none is out of u6
        while (from != 0) {
            const sq: Square = popLsb(&from);
            if (flag == MoveFlags.capture) {
                list[len.*] = Move.init(MoveFlags.prc_queen, sq, to);
                list[len.* + 1] = Move.init(MoveFlags.prc_rook, sq, to);
                list[len.* + 2] = Move.init(MoveFlags.prc_bishop, sq, to);
                list[len.* + 3] = Move.init(MoveFlags.prc_knight, sq, to);
            } else {
                list[len.*] = Move.init(MoveFlags.pr_queen, sq, to);
                list[len.* + 1] = Move.init(MoveFlags.pr_rook, sq, to);
                list[len.* + 2] = Move.init(MoveFlags.pr_bishop, sq, to);
                list[len.* + 3] = Move.init(MoveFlags.pr_knight, sq, to);
            }
            len.* += 4;
        }
    }

    pub inline fn displayMoves(writer: *std.Io.Writer, list: []Move) !void {
        writer.print("Number of moves: {d}\n", .{list.len}) catch unreachable;
        for (list) |item| {
            try item.printUCI(writer);
            writer.print(", {}\n", .{item.getFlags()}) catch unreachable;
        }
    }

    pub fn printUCI(self: Move, writer: *std.Io.Writer) !void {
        try writer.print("{s}{s}", .{ self.getFrom().str(), self.getTo().str() });
        if (self.isPromotion()) {
            try writer.print("{c}", .{prom_move_type_string[self.flags][0]});
        }
    }

    pub fn printUCIDebug(self: Move) void {
        var buffer: [64]u8 = undefined;
        const stderr = std.debug.lockStderr(&buffer);
        defer std.debug.unlockStderr();
        self.printUCI(&stderr.file_writer.interface) catch unreachable;
        stderr.file_writer.interface.print(" with flag {}\n", .{self.getFlags()}) catch unreachable;
        stderr.file_writer.flush() catch unreachable;
    }
};

pub const prom_move_type_string = [_][]const u8{ "", "", "", "", "", "", "", "", "n", "b", "r", "q", "n", "b", "r", "q" };

pub const MoveFlags = enum(u4) {
    quiet = 0b0000,
    double_push = 0b0001,
    oo = 0b0010,
    ooo = 0b0011,
    capture = 0b0100,
    en_passant = 0b0101,
    pr_knight = 0b1000,
    pr_bishop = 0b1001,
    pr_rook = 0b1010,
    pr_queen = 0b1011,
    prc_knight = 0b1100,
    prc_bishop = 0b1101,
    prc_rook = 0b1110,
    prc_queen = 0b1111,

    pub inline fn promoteType(self: MoveFlags) PieceType {
        std.debug.assert(self.index() >= 8);
        return switch (self) {
            MoveFlags.pr_knight, MoveFlags.prc_knight => PieceType.knight,
            MoveFlags.pr_bishop, MoveFlags.prc_bishop => PieceType.bishop,
            MoveFlags.pr_rook, MoveFlags.prc_rook => PieceType.rook,
            MoveFlags.pr_queen, MoveFlags.prc_queen => PieceType.queen,
            else => PieceType.none,
        };
    }

    pub inline fn index(self: MoveFlags) u4 {
        return @backingInt(self);
    }
};

pub const GenerationType = enum(u3) {
    quiet,
    capture,
    all,

    pub inline fn index(self: GenerationType) u8 {
        return @backingInt(self);
    }
};

pub const Value = i16;
pub const ValueExtended = i64;
pub const Depth = Value;

pub const max_moves = 218;
pub const max_plies = 255;

pub const value_zero: Value = 0;
pub const value_draw: Value = 0;
pub const value_stalemate: Value = 0;

pub const value_mate: Value = 32000;
pub const value_mate_in_max_depth: Value = value_mate - max_plies;
pub const value_mated_in_max_depth: Value = -value_mate_in_max_depth;
pub const value_infinite: Value = value_mate + 1;
pub const value_none: Value = value_mate + 2;

pub inline fn valueToTT(v: Value, ply: u8) Value {
    if (v > value_mate_in_max_depth) return v +| ply;
    if (v < value_mated_in_max_depth) return v -| ply;
    return v;
}

pub inline fn valueFromTT(v: Value, ply: u8) Value {
    if (v > value_mate_in_max_depth) return v -| ply;
    if (v < value_mated_in_max_depth) return v +| ply;
    return v;
}

pub inline fn isValueMate(score: Value) bool {
    return @abs(score) > value_mate_in_max_depth;
}

////// Interface //////

pub const TimePoint = i64; // A value in milliseconds

pub inline fn now(io: std.Io) TimePoint {
    return std.Io.Timestamp.now(io, .real).toMilliseconds();
}

pub const TableBound = enum(u2) {
    none,
    exact,
    lowerbound,
    upperbound,
};

////// Bitboard //////

pub const Bitboard = u64;

pub const file: Bitboard = 0x0101010101010101; // A file
pub const rank: Bitboard = 0xFF; // First rank
pub const diagonal_clockwise: Bitboard = 0b1000000001000000001000000001000000001000000001000000001000000001;
pub const diagonal_counter_clockwise: Bitboard = 0b0000000100000010000001000000100000010000001000000100000010000000;
pub const filter_left = file | (file >> 1) | (file >> 2) | (file >> 3);
pub const filter_right = (file >> 4) | (file >> 5) | (file >> 6) | (file >> 7);

pub const mask_file = [_]Bitboard{ file, file << 1, file << 2, file << 3, file << 4, file << 5, file << 6, file << 7 };
pub const mask_rank = [_]Bitboard{ rank, rank << (board_size * 1), rank << (board_size * 2), rank << (board_size * 3), rank << (board_size * 4), rank << (board_size * 5), rank << (board_size * 6), rank << (board_size * 7) };

pub const mask_diagonal = [_]Bitboard{
    0x80,               0x8040,             0x804020,
    0x80402010,         0x8040201008,       0x804020100804,
    0x80402010080402,   0x8040201008040201, 0x4020100804020100,
    0x2010080402010000, 0x1008040201000000, 0x804020100000000,
    0x402010000000000,  0x201000000000000,  0x100000000000000,
};

pub const mask_anti_diagonal = [_]Bitboard{
    0x1,                0x102,              0x10204,
    0x1020408,          0x102040810,        0x10204081020,
    0x1020408102040,    0x102040810204080,  0x204081020408000,
    0x408102040800000,  0x810204080000000,  0x1020408000000000,
    0x2040800000000000, 0x4080000000000000, 0x8000000000000000,
};

pub const mask_light_square: Bitboard = 0x55AA55AA55AA55AA;
pub const mask_dark_square: Bitboard = ~mask_light_square;

pub fn printBitboardDebug(b: Bitboard) void {
    var i: i32 = board_size2 - board_size;
    while (i >= 0) : (i -= board_size) {
        var j: i32 = 0;
        while (j < board_size) : (j += 1) {
            if ((b >> @intCast(i + j)) & 1 != 0) {
                std.debug.print("1 ", .{});
            } else {
                std.debug.print("0 ", .{});
            }
        }
        std.debug.print("\n", .{});
    }
    std.debug.print("\n", .{});
}

pub inline fn popcount(x: Bitboard) i32 {
    return @intCast(@popCount(x));
}

pub inline fn lsb(x: Bitboard) u7 {
    return @ctz(x);
}

pub inline fn popLsb(noalias x: *Bitboard) Square {
    const l: u7 = lsb(x.*);
    x.* &= x.* - 1;
    return @fromBackingInt(@intCast(l));
}
