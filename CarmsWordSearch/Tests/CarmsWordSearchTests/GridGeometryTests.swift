import XCTest
@testable import CarmsWordSearch

final class GridGeometryTests: XCTestCase {

    func test_layout_centers_grid_in_square_bounds() {
        // 4x4 grid in a 200x200 view with 10pt padding
        let layout = GridGeometry.layout(gridSize: 4,
                                         viewSize: CGSize(width: 200, height: 200),
                                         padding: 10)
        // Available 180x180; cellSide = 45; total = 180; origin (10, 10)
        XCTAssertEqual(layout.cellSide, 45, accuracy: 0.001)
        XCTAssertEqual(layout.origin.x, 10, accuracy: 0.001)
        XCTAssertEqual(layout.origin.y, 10, accuracy: 0.001)
    }

    func test_layout_centers_grid_in_landscape_bounds() {
        // 4x4 grid in a 400x200 view with 10pt padding — square fits in shorter dim
        let layout = GridGeometry.layout(gridSize: 4,
                                         viewSize: CGSize(width: 400, height: 200),
                                         padding: 10)
        XCTAssertEqual(layout.cellSide, 45, accuracy: 0.001)
        // Centered horizontally: (400 - 180) / 2 = 110
        XCTAssertEqual(layout.origin.x, 110, accuracy: 0.001)
        XCTAssertEqual(layout.origin.y, 10, accuracy: 0.001)
    }

    func test_cell_at_point_returns_top_left_cell_for_origin() {
        let layout = GridGeometry.layout(gridSize: 4,
                                         viewSize: CGSize(width: 200, height: 200),
                                         padding: 10)
        // Just inside the top-left cell
        let cell = GridGeometry.cell(at: CGPoint(x: 11, y: 11), layout: layout, gridSize: 4)
        XCTAssertEqual(cell, GridCell(row: 0, col: 0))
    }

    func test_cell_at_point_returns_bottom_right_cell() {
        let layout = GridGeometry.layout(gridSize: 4,
                                         viewSize: CGSize(width: 200, height: 200),
                                         padding: 10)
        // Just inside the bottom-right cell
        let cell = GridGeometry.cell(at: CGPoint(x: 189, y: 189), layout: layout, gridSize: 4)
        XCTAssertEqual(cell, GridCell(row: 3, col: 3))
    }

    func test_cell_at_point_returns_nil_outside_grid() {
        let layout = GridGeometry.layout(gridSize: 4,
                                         viewSize: CGSize(width: 200, height: 200),
                                         padding: 10)
        XCTAssertNil(GridGeometry.cell(at: CGPoint(x: 5, y: 5), layout: layout, gridSize: 4))
        XCTAssertNil(GridGeometry.cell(at: CGPoint(x: 195, y: 100), layout: layout, gridSize: 4))
    }

    func test_center_for_cell_returns_geometric_center() {
        let layout = GridGeometry.layout(gridSize: 4,
                                         viewSize: CGSize(width: 200, height: 200),
                                         padding: 10)
        // Cell (0,0): origin (10,10), side 45, center (32.5, 32.5)
        let c = GridGeometry.center(of: GridCell(row: 0, col: 0), layout: layout)
        XCTAssertEqual(c.x, 32.5, accuracy: 0.001)
        XCTAssertEqual(c.y, 32.5, accuracy: 0.001)
    }
}
